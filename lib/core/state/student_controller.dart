import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/filieres.dart';
import '../notifications/notification_service.dart';

/// État de session et profil étudiant synchronisé avec FirebaseAuth & Firestore.
class StudentController extends ChangeNotifier {
  StudentController._();
  static final StudentController instance = StudentController._();

  static const _prefsKey = 'student_profile_cache_v2';
  static const int defaultFiliereChangeDays = 60;
  static const _serverTimeout = Duration(seconds: 10);

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  StreamSubscription<User?>? _authSub;
  bool _initialized = false;
  bool _loading = true;

  String _uid = '';
  String _name = '';
  String _email = '';
  String? _filiereId;
  String? _domainId;
  DateTime? _lastFiliereChangeAt;
  int _filiereChangeDays = defaultFiliereChangeDays;

  bool _digest = true;
  bool _alerts = true;

  bool get isLoading => _loading;
  bool get isAuthenticated => _auth.currentUser != null;
  String get uid => _uid;
  String get name => _name;
  String get email => _email;
  String? get filiereId => _filiereId;
  String? get domainId => _domainId ?? filiere?.domainId;
  Filiere? get filiere => filiereById(_filiereId);
  FiliereDomain? get domain =>
      domainId == null ? null : domainById(domainId);
  bool get isOnboarded => isAuthenticated && filiere != null;
  bool get needsFiliereSelection => isAuthenticated && filiere == null;

  DateTime? get lastFiliereChangeAt => _lastFiliereChangeAt;
  int get filiereChangeDays => _filiereChangeDays;

  bool get digestEnabled => _digest;
  bool get alertsEnabled => _alerts;

  DateTime? get nextFiliereChangeDate {
    final last = _lastFiliereChangeAt;
    if (last == null) return null;
    return last.add(Duration(days: _filiereChangeDays));
  }

  bool get canChangeFiliere {
    final next = nextFiliereChangeDate;
    if (next == null) return true;
    return !DateTime.now().isBefore(next);
  }

  String get firstName {
    final n = _name.trim();
    if (n.isEmpty) return '';
    return n.split(RegExp(r'\s+')).first;
  }

  String get initials {
    final parts =
        _name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  Future<void> load() async {
    if (_initialized) return;
    _initialized = true;

    await _loadLocalPrefs();
    final current = _auth.currentUser;
    if (current != null) {
      _uid = current.uid;
      _email = current.email ?? '';
      if (_name.isEmpty) _name = current.displayName ?? '';
      await _syncFromServer(current);
    } else {
      _clearProfileState();
    }
    _loading = false;
    notifyListeners();

    _authSub = _auth.authStateChanges().listen((user) async {
      if (user == null) {
        _clearProfileState();
        _loading = false;
        notifyListeners();
      } else {
        _uid = user.uid;
        _email = user.email ?? '';
        if (_name.isEmpty) _name = user.displayName ?? '';
        await _syncFromServer(user);
        _loading = false;
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> refreshProfile() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _syncFromServer(user);
    notifyListeners();
  }

  Future<void> _syncFromServer(User user) async {
    await _loadConfig();
    try {
      final doc = await _db
          .collection('users')
          .doc(user.uid)
          .get()
          .timeout(_serverTimeout);
      if (doc.exists) {
        final data = doc.data()!;
        _name = (data['name'] as String?)?.trim().isNotEmpty == true
            ? data['name'] as String
            : (user.displayName ?? '');
        _filiereId = data['filiereId'] as String?;
        _domainId =
            data['domainId'] as String? ?? filiereById(_filiereId)?.domainId;
        final ts = data['lastFiliereChangeAt'];
        _lastFiliereChangeAt = ts is Timestamp ? ts.toDate() : null;
        await _saveLocalPrefs();
        await _syncNotifications();
      } else {
        _name = user.displayName ?? _name;
        _filiereId = null;
        _domainId = null;
        _lastFiliereChangeAt = null;
        await _saveLocalPrefs();
      }
    } catch (e) {
      debugPrint('[StudentController] Sync Firestore impossible : $e');
      await NotificationService.instance.retryPendingTopics();
    }
  }

  /// Vérifie la connectivité réelle avec Firestore avant une mutation critique
  /// (évite qu'une écriture hors ligne reste bloquée ou en attente locale).
  Future<void> _ensureServerReachable() async {
    final doc = await _db
        .collection('config')
        .doc('app')
        .get(const GetOptions(source: Source.server))
        .timeout(_serverTimeout);
    final days = doc.data()?['filiereChangeDays'];
    if (days is int && days > 0) {
      _filiereChangeDays = days;
    }
  }

  Future<void> _loadConfig() async {
    try {
      final doc = await _db
          .collection('config')
          .doc('app')
          .get()
          .timeout(_serverTimeout);
      final days = doc.data()?['filiereChangeDays'];
      if (days is int && days > 0) {
        _filiereChangeDays = days;
      }
    } catch (e) {
      debugPrint('[StudentController] Lecture config/app impossible : $e');
    }
  }

  Future<void> _loadLocalPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null) return;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      _digest = m['digest'] as bool? ?? true;
      _alerts = m['alerts'] as bool? ?? true;
      _filiereChangeDays =
          m['filiereChangeDays'] as int? ?? defaultFiliereChangeDays;
      final cachedUid = m['uid'] as String?;
      if (cachedUid != null && cachedUid == _auth.currentUser?.uid) {
        _uid = cachedUid;
        _name = m['name'] as String? ?? '';
        _email = m['email'] as String? ?? '';
        _filiereId = m['filiereId'] as String?;
        _domainId = m['domainId'] as String?;
        final lastMs = m['lastFiliereChangeAtMs'] as int?;
        _lastFiliereChangeAt = lastMs != null
            ? DateTime.fromMillisecondsSinceEpoch(lastMs)
            : null;
      }
    } catch (e) {
      debugPrint('[StudentController] Chargement cache local : $e');
    }
  }

  Future<void> _saveLocalPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode({
          'uid': _uid,
          'name': _name,
          'email': _email,
          'filiereId': _filiereId,
          'domainId': _domainId,
          'lastFiliereChangeAtMs':
              _lastFiliereChangeAt?.millisecondsSinceEpoch,
          'filiereChangeDays': _filiereChangeDays,
          'digest': _digest,
          'alerts': _alerts,
        }),
      );
    } catch (e) {
      debugPrint('[StudentController] Sauvegarde cache local : $e');
    }
  }

  void _clearProfileState() {
    _uid = '';
    _name = '';
    _email = '';
    _filiereId = null;
    _domainId = null;
    _lastFiliereChangeAt = null;
  }

  /// Inscription Firebase Auth. Le profil Firestore est créé au choix de filière.
  Future<String?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedName.isEmpty) return 'Indique ton nom complet.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmedEmail)) {
      return 'Adresse e-mail invalide.';
    }
    if (password.length < 6) {
      return 'Le mot de passe doit contenir au moins 6 caractères.';
    }

    try {
      final cred = await _auth
          .createUserWithEmailAndPassword(
            email: trimmedEmail,
            password: password,
          )
          .timeout(_serverTimeout);
      final user = cred.user;
      if (user != null) {
        await user.updateDisplayName(trimmedName);
        _uid = user.uid;
        _email = trimmedEmail;
        _name = trimmedName;
        _filiereId = null;
        _domainId = null;
        _lastFiliereChangeAt = null;
        await _saveLocalPrefs();
        notifyListeners();
      }
      return null;
    } on FirebaseAuthException catch (e) {
      debugPrint(
        '[StudentController] register FirebaseAuthException: ${e.code} ${e.message}',
      );
      return _mapAuthError(e);
    } on TimeoutException {
      return 'Hors ligne : vérifie ta connexion Internet et réessaie.';
    } catch (e) {
      debugPrint('[StudentController] register erreur: $e');
      return 'Impossible de créer le compte pour le moment. Réessaie.';
    }
  }

  /// Connexion Firebase Auth.
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmedEmail)) {
      return 'Adresse e-mail invalide.';
    }
    if (password.isEmpty) {
      return 'Indique ton mot de passe.';
    }

    try {
      final cred = await _auth
          .signInWithEmailAndPassword(
            email: trimmedEmail,
            password: password,
          )
          .timeout(_serverTimeout);
      final user = cred.user;
      if (user != null) {
        _uid = user.uid;
        _email = user.email ?? trimmedEmail;
        await _syncFromServer(user);
        notifyListeners();
      }
      return null;
    } on FirebaseAuthException catch (e) {
      debugPrint(
        '[StudentController] login FirebaseAuthException: ${e.code} ${e.message}',
      );
      return _mapAuthError(e);
    } on TimeoutException {
      return 'Hors ligne : vérifie ta connexion Internet et réessaie.';
    } catch (e) {
      debugPrint('[StudentController] login erreur: $e');
      return 'Connexion impossible pour le moment. Vérifie ta connexion.';
    }
  }

  /// Envoi d'un e-mail de réinitialisation de mot de passe.
  Future<String?> sendPasswordReset(String email) async {
    final trimmedEmail = email.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmedEmail)) {
      return 'Indique une adresse e-mail valide.';
    }
    try {
      await _auth
          .sendPasswordResetEmail(email: trimmedEmail)
          .timeout(_serverTimeout);
      return null;
    } on FirebaseAuthException catch (e) {
      debugPrint('[StudentController] reset FirebaseAuthException: ${e.code}');
      return _mapAuthError(e);
    } on TimeoutException {
      return 'Hors ligne : vérifie ta connexion Internet et réessaie.';
    } catch (e) {
      debugPrint('[StudentController] reset erreur: $e');
      return 'Impossible d\'envoyer l\'e-mail de réinitialisation.';
    }
  }

  /// Choix initial de la filière (lastFiliereChangeAt reste null).
  Future<String?> completeOnboarding(String filiereId) async {
    final user = _auth.currentUser;
    final selected = filiereById(filiereId);
    if (user == null || selected == null) {
      return 'Session invalide. Reconnecte-toi.';
    }
    final resolvedName = _name.trim().isNotEmpty
        ? _name.trim()
        : (user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : 'Étudiant');

    try {
      await _ensureServerReachable();
      await _db
          .collection('users')
          .doc(user.uid)
          .set({
            'name': resolvedName,
            'filiereId': selected.id,
            'domainId': selected.domainId,
            'createdAt': FieldValue.serverTimestamp(),
            'lastFiliereChangeAt': null,
          })
          .timeout(_serverTimeout);
      _uid = user.uid;
      _name = resolvedName;
      _email = user.email ?? _email;
      _filiereId = selected.id;
      _domainId = selected.domainId;
      _lastFiliereChangeAt = null;
      await _saveLocalPrefs();
      await _syncNotifications();
      notifyListeners();
      return null;
    } on FirebaseException catch (e) {
      debugPrint(
        '[StudentController] completeOnboarding erreur: ${e.code} ${e.message}',
      );
      return _mapFirestoreError(e);
    } on TimeoutException {
      return 'Hors ligne : vérifie ta connexion Internet et réessaie.';
    } catch (e) {
      debugPrint('[StudentController] completeOnboarding erreur: $e');
      return 'Impossible d\'enregistrer ta filière. Vérifie ta connexion.';
    }
  }

  /// Changement de filière depuis le profil (soumis au délai config/app).
  Future<String?> changeFiliere(String newFiliereId) async {
    final user = _auth.currentUser;
    final selected = filiereById(newFiliereId);
    if (user == null || selected == null) {
      return 'Session invalide.';
    }
    if (selected.id == _filiereId) return null;

    try {
      await _ensureServerReachable();
      if (!canChangeFiliere) {
        return 'Changement bloqué pendant le délai réglementaire.';
      }
      await _db
          .collection('users')
          .doc(user.uid)
          .update({
            'filiereId': selected.id,
            'domainId': selected.domainId,
            'lastFiliereChangeAt': FieldValue.serverTimestamp(),
          })
          .timeout(_serverTimeout);
      _filiereId = selected.id;
      _domainId = selected.domainId;
      _lastFiliereChangeAt = DateTime.now();
      await _syncFromServer(user);
      notifyListeners();
      return null;
    } on FirebaseException catch (e) {
      debugPrint(
        '[StudentController] changeFiliere erreur: ${e.code} ${e.message}',
      );
      return _mapFirestoreError(e);
    } on TimeoutException {
      return 'Hors ligne : vérifie ta connexion Internet et réessaie.';
    } catch (e) {
      debugPrint('[StudentController] changeFiliere erreur: $e');
      return 'Impossible de changer de filière. Vérifie ta connexion.';
    }
  }

  Future<void> setDigest(bool value) async {
    _digest = value;
    notifyListeners();
    await _saveLocalPrefs();
    await _syncNotifications();
  }

  Future<void> setAlerts(bool value) async {
    _alerts = value;
    notifyListeners();
    await _saveLocalPrefs();
    await _syncNotifications();
  }

  Future<void> _syncNotifications() async {
    if (!isAuthenticated || domainId == null) return;
    await NotificationService.instance.syncTopics(
      domainId: domainId,
      digestEnabled: _digest,
      alertsEnabled: _alerts,
    );
  }

  Future<void> logout() async {
    await NotificationService.instance.clearAllSubscriptions();
    await _auth.signOut();
    _clearProfileState();
    await _saveLocalPrefs();
    notifyListeners();
  }

  /// Supprime le profil Firestore puis le compte Firebase Auth.
  /// Réauthentifie d'abord pour éviter de supprimer Firestore si Auth échoue.
  Future<String?> deleteAccount({required String currentPassword}) async {
    final user = _auth.currentUser;
    if (user == null) return 'Aucun compte connecté.';
    if (currentPassword.isEmpty) {
      return 'Saisis ton mot de passe pour confirmer la suppression.';
    }

    try {
      if (user.email != null) {
        final cred = EmailAuthProvider.credential(
          email: user.email!,
          password: currentPassword,
        );
        await user.reauthenticateWithCredential(cred).timeout(_serverTimeout);
      }

      await _ensureServerReachable();
      await _db.collection('users').doc(user.uid).delete().timeout(_serverTimeout);
      await user.delete().timeout(_serverTimeout);
      await NotificationService.instance.clearAllSubscriptions();
      _clearProfileState();
      await _saveLocalPrefs();
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      debugPrint(
        '[StudentController] deleteAccount Auth erreur: ${e.code} ${e.message}',
      );
      return _mapAuthError(e);
    } on FirebaseException catch (e) {
      debugPrint(
        '[StudentController] deleteAccount Firestore erreur: ${e.code} ${e.message}',
      );
      return _mapFirestoreError(e);
    } on TimeoutException {
      return 'Hors ligne : vérifie ta connexion Internet et réessaie.';
    } catch (e) {
      debugPrint('[StudentController] deleteAccount erreur: $e');
      return 'Impossible de supprimer le compte. Vérifie ta connexion.';
    }
  }

  static String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Cette adresse e-mail est déjà utilisée.';
      case 'invalid-email':
        return 'Adresse e-mail invalide.';
      case 'weak-password':
        return 'Mot de passe trop faible (6 caractères minimum).';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-mail ou mot de passe incorrect.';
      case 'user-disabled':
        return 'Ce compte a été désactivé.';
      case 'too-many-requests':
        return 'Trop de tentatives. Patiente un instant avant de réessayer.';
      case 'network-request-failed':
        return 'Hors ligne : vérifie ta connexion Internet et réessaie.';
      case 'requires-recent-login':
        return 'Par sécurité, saisis ton mot de passe pour confirmer la suppression.';
      default:
        return 'Erreur d\'authentification (${e.code}).';
    }
  }

  static String _mapFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'unavailable':
        return 'Hors ligne : vérifie ta connexion Internet et réessaie.';
      case 'permission-denied':
        return 'Action refusée par les règles de sécurité (délai ou droits).';
      default:
        return 'Erreur serveur (${e.code}).';
    }
  }
}
