import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'services/api_service.dart';
import 'state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? firebaseInitError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    firebaseInitError = e.toString();
  }

  runApp(RedeHabitApp(firebaseInitError: firebaseInitError));
}

class RedeHabitApp extends StatelessWidget {
  const RedeHabitApp({super.key, this.firebaseInitError});

  final String? firebaseInitError;

  static const _apiBaseUrlFromEnv = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get _defaultApiBaseUrl {
    if (_apiBaseUrlFromEnv.trim().isNotEmpty) {
      return _apiBaseUrlFromEnv.trim();
    }

    if (kIsWeb) {
      return 'http://localhost:3333';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3333';
    }

    return 'http://localhost:3333';
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppController(
        apiService: ApiService(baseUrl: _defaultApiBaseUrl),
        firebaseInitError: firebaseInitError,
      ),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Rede Habit',
        theme: ThemeData(
          colorScheme: const ColorScheme(
            brightness: Brightness.dark,
            primary: Color(0xFFF97316),
            onPrimary: Color(0xFF141414),
            secondary: Color(0xFF38BDF8),
            onSecondary: Color(0xFF0A0A0A),
            error: Color(0xFFEF4444),
            onError: Colors.white,
            surface: Color(0xFF12243D),
            onSurface: Color(0xFFE2E8F0),
          ),
          useMaterial3: true,
          scaffoldBackgroundColor: Colors.transparent,
          textTheme: GoogleFonts.spaceGroteskTextTheme().apply(
            bodyColor: const Color(0xFFE2E8F0),
            displayColor: const Color(0xFFF8FAFC),
          ),
          appBarTheme: const AppBarTheme(
            elevation: 0,
            centerTitle: false,
            backgroundColor: Colors.transparent,
            foregroundColor: Color(0xFFF8FAFC),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFF0E1F34),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0x335E86AB)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0x335E86AB)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFF38BDF8)),
            ),
          ),
          snackBarTheme: SnackBarThemeData(
            backgroundColor: const Color(0xFF12243D),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        home: const RootScreen(),
      ),
    );
  }
}

class RootScreen extends StatelessWidget {
  const RootScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, controller, _) {
        if (!controller.isAuthReady) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (controller.firebaseInitError != null) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Falha ao inicializar Firebase.\n\n${controller.firebaseInitError}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        if (controller.isAuthenticated) {
          return const HomeShell();
        }

        return const AuthScreen();
      },
    );
  }
}
