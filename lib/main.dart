import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'home_page.dart';

import 'providers/settings_provider.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().init();
  runApp(const ProviderScope(child: MainApp()));
}

class MainApp extends ConsumerWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return MaterialApp(
      title: 'Warp Send',
      debugShowCheckedModeBanner: false,
      theme: _buildLightTheme(),
      darkTheme: _buildDarkTheme(),
      themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child){
        final scaleFactor = settings.fontSize / 14.0;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 600.0
          
            ),
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scaleFactor),
              ),
              child: child!,
            ),
          ),
        );
        
      },
      home: const HomePage(),
    );
  }
}

ThemeData _buildLightTheme() {
  final base = ThemeData.light();

  const Color darkerBackgroundColor = Color(0xFFD0D4E8);

  return base.copyWith(
    scaffoldBackgroundColor: darkerBackgroundColor,
    primaryColor: const Color(0xFF7C4DFF),
    colorScheme: base.colorScheme.copyWith(
      primary: const Color(0xFF7C4DFF),
      secondary: const Color(0xFF935CFF),
      background: darkerBackgroundColor,
      surface: Colors.white,
      onPrimary: Colors.white,
      onSurface: Colors.black87,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      foregroundColor: Colors.black87,
    ),
    cardColor: Colors.white.withOpacity(0.85),

    textTheme: GoogleFonts.interTextTheme(base.textTheme),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF7C4DFF),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
  );
}

ThemeData _buildDarkTheme() {
  final base = ThemeData.dark();

  return base.copyWith(
    scaffoldBackgroundColor: const Color(0xFF10101C),
    primaryColor: const Color(0xFF8E7BFF),
    colorScheme: base.colorScheme.copyWith(
      primary: const Color(0xFF8E7BFF),
      secondary: const Color(0xFFB192FF),
      background: const Color(0xFF10101C),
      surface: const Color(0xFF1D1A2D),
      onPrimary: Colors.white,
      onSurface: Colors.white70,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      foregroundColor: Colors.white,
    ),
    cardColor: const Color(0xFF1D1A2D).withOpacity(0.95),

    textTheme: GoogleFonts.interTextTheme(
      base.textTheme,
    ).apply(
      bodyColor: Colors.white,
      displayColor: Colors.white,
      ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF8E7BFF),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
  );
}
