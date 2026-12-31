import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/notifications/notification_service.dart';
import 'core/state/student_controller.dart';
import 'core/theme/theme_controller.dart';
import 'core/theme/veilloo_theme.dart';
import 'core/utils/read_status.dart';
import 'features/auth/presentation/welcome_screen.dart';
import 'features/bookmarks/data/bookmarks_repository.dart';
import 'features/filieres/presentation/filiere_picker_screen.dart';
import 'features/news/data/news_repository.dart';
import 'features/news/presentation/main_shell.dart';
import 'firebase_options.dart'; // généré par : flutterfire configure

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await initializeDateFormatting('fr_FR');
  await BookmarksRepository.instance.load();
  await ReadStatus.instance.load();
  await ThemeController.instance.load();
  await StudentController.instance.load();
  runApp(const VeilloCampusApp());
}

class VeilloCampusApp extends StatefulWidget {
  const VeilloCampusApp({super.key});

  @override
  State<VeilloCampusApp> createState() => _VeilloCampusAppState();
}

class _VeilloCampusAppState extends State<VeilloCampusApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService.instance.init(navigatorKey, NewsRepository());
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ThemeController.instance,
        StudentController.instance,
      ]),
      builder: (context, _) {
        final student = StudentController.instance;
        final Widget home;
        if (student.isLoading) {
          home = const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        } else if (!student.isAuthenticated) {
          home = const WelcomeScreen();
        } else if (student.needsFiliereSelection) {
          home = const FilierePickerScreen(onboarding: true);
        } else {
          home = const MainShell();
        }

        return MaterialApp(
          title: 'Veillo Campus',
          navigatorKey: navigatorKey,
          debugShowCheckedModeBanner: false,
          themeMode: ThemeController.instance.themeMode,
          theme: VeillooTheme.light(),
          darkTheme: VeillooTheme.dark(),
          home: home,
        );
      },
    );
  }
}
