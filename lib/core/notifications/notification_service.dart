import 'dart:convert';
import 'dart:io' show Platform;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/news/data/news_repository.dart';
import '../../features/news/presentation/detail_screen.dart';
import '../constants/filieres.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  GlobalKey<NavigatorState>? _navigatorKey;
  NewsRepository? _repo;
  bool _initialized = false;

  final _fcm = FirebaseMessaging.instance;
  final _local = FlutterLocalNotificationsPlugin();

  static const _pendingOpsKey = 'fcm_pending_topic_ops_v1';
  static const _activeTopicsKey = 'fcm_active_topics_v1';

  static const _channel = AndroidNotificationChannel(
    'campus_news',
    'Actualités Veillo Campus',
    importance: Importance.high,
  );

  static String digestTopic(String domainId) => 'campus_${domainId}_digest';
  static String alertsTopic(String domainId) => 'campus_${domainId}_alerts';

  Future<void> init(
    GlobalKey<NavigatorState> navigatorKey,
    NewsRepository repo,
  ) async {
    _navigatorKey = navigatorKey;
    _repo = repo;
    if (_initialized) return;
    _initialized = true;

    try {
      await _fcm.requestPermission();
      await _fcm.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      await _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_channel);
      await _local.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_stat_notify'),
          iOS: DarwinInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (r) {
          final id = r.payload;
          if (id != null && id.isNotEmpty) _openArticle(id);
        },
      );

      FirebaseMessaging.onMessage.listen(_onForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_onTap);
      final initial = await _fcm.getInitialMessage();
      if (initial != null) _onTap(initial);
    } catch (e) {
      debugPrint('[NotificationService] Init erreur : $e');
    }

    await retryPendingTopics();
  }

  /// Synchronise les abonnements FCM pour le domaine et les préférences donnés.
  /// En cas de coupure réseau, les opérations échouées sont conservées pour reprise.
  Future<void> syncTopics({
    required String? domainId,
    required bool digestEnabled,
    required bool alertsEnabled,
  }) async {
    final desired = <String>{};
    if (domainId != null && domainId.isNotEmpty) {
      if (digestEnabled) desired.add(digestTopic(domainId));
      if (alertsEnabled) desired.add(alertsTopic(domainId));
    }

    final prefs = await SharedPreferences.getInstance();
    final previous =
        (prefs.getStringList(_activeTopicsKey) ?? const <String>[]).toSet();

    // Désabonnement des anciens topics (y compris d'autres domaines si besoin)
    final allKnown = <String>{
      ...previous,
      for (final d in filiereDomains) ...[
        digestTopic(d.id),
        alertsTopic(d.id),
      ],
    };

    final ops = await _loadPendingOps();
    for (final topic in allKnown) {
      if (desired.contains(topic)) {
        ops[topic] = 'sub';
      } else if (previous.contains(topic)) {
        ops[topic] = 'unsub';
      }
    }
    await _savePendingOps(ops);
    await prefs.setStringList(_activeTopicsKey, desired.toList());
    await retryPendingTopics();
  }

  /// Désabonne de tous les topics connus (déconnexion ou suppression de compte).
  Future<void> clearAllSubscriptions() async {
    final prefs = await SharedPreferences.getInstance();
    final previous =
        (prefs.getStringList(_activeTopicsKey) ?? const <String>[]).toSet();
    final ops = await _loadPendingOps();
    for (final d in filiereDomains) {
      ops[digestTopic(d.id)] = 'unsub';
      ops[alertsTopic(d.id)] = 'unsub';
    }
    for (final t in previous) {
      ops[t] = 'unsub';
    }
    await _savePendingOps(ops);
    await prefs.setStringList(_activeTopicsKey, const <String>[]);
    await retryPendingTopics();
  }

  /// Retente les abonnements / désabonnements en attente après une coupure réseau.
  Future<void> retryPendingTopics() async {
    final ops = await _loadPendingOps();
    if (ops.isEmpty) return;

    final remaining = <String, String>{};
    for (final entry in ops.entries) {
      try {
        if (entry.value == 'sub') {
          await _fcm.subscribeToTopic(entry.key);
        } else {
          await _fcm.unsubscribeFromTopic(entry.key);
        }
      } catch (e) {
        debugPrint(
          '[NotificationService] Échec ${entry.value} ${entry.key} : $e',
        );
        remaining[entry.key] = entry.value;
      }
    }
    await _savePendingOps(remaining);
  }

  Future<Map<String, String>> _loadPendingOps() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_pendingOpsKey);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (e) {
      debugPrint('[NotificationService] Lecture pending ops : $e');
      return {};
    }
  }

  Future<void> _savePendingOps(Map<String, String> ops) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (ops.isEmpty) {
        await prefs.remove(_pendingOpsKey);
      } else {
        await prefs.setString(_pendingOpsKey, jsonEncode(ops));
      }
    } catch (e) {
      debugPrint('[NotificationService] Sauvegarde pending ops : $e');
    }
  }

  void _onForeground(RemoteMessage m) {
    if (FirebaseAuth.instance.currentUser == null) return;
    final n = m.notification;
    if (n == null || !Platform.isAndroid) return;
    _local.show(
      m.hashCode,
      n.title,
      n.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_stat_notify',
          color: const Color(0xFF0F4C3A),
        ),
      ),
      payload: m.data['articleId'] as String?,
    );
  }

  void _onTap(RemoteMessage m) {
    if (FirebaseAuth.instance.currentUser == null) return;
    final id = m.data['articleId'] as String?;
    if (id != null && id.isNotEmpty) _openArticle(id);
  }

  Future<void> _openArticle(String id) async {
    if (FirebaseAuth.instance.currentUser == null) return;
    final repo = _repo;
    final nav = _navigatorKey?.currentState;
    if (repo == null || nav == null) return;
    try {
      final article = await repo.getById(id);
      if (article == null) return;
      nav.push(MaterialPageRoute(builder: (_) => DetailScreen(article: article)));
    } catch (e) {
      debugPrint('[NotificationService] Ouverture article $id impossible : $e');
    }
  }
}
