import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'halaman/halaman_dashboard.dart';
import 'provider/provider_dashboard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFFF0F3FE),
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const AplikasiDashboardUasIot());
}

class AplikasiDashboardUasIot extends StatelessWidget {
  const AplikasiDashboardUasIot({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ProviderDashboard>(
      create: (_) => ProviderDashboard(),
      child: MaterialApp(
        title: 'Dashboard UAS IoT',
        debugShowCheckedModeBanner: false,
        theme: temaAplikasi(),
        home: const HalamanDashboard(),
      ),
    );
  }
}

/// Tema utama aplikasi, dipisahkan agar dapat dipakai ulang oleh pengujian UI.
ThemeData temaAplikasi() {
  const warnaUtama = Color(0xFF3D6BFF);
  const warnaGelap = Color(0xFF101828);

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto',
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: warnaUtama,
          brightness: Brightness.light,
        ).copyWith(
          primary: warnaUtama,
          secondary: const Color(0xFFE9F9A6),
          surface: Colors.white,
        ),
    scaffoldBackgroundColor: const Color(0xFFF0F3FE),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: warnaGelap,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      titleTextStyle: TextStyle(
        color: warnaGelap,
        fontFamily: 'Roboto',
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      labelStyle: const TextStyle(color: Color(0xFF6B7280)),
      hintStyle: const TextStyle(color: Color(0xFFB0B6C6)),
      prefixIconColor: const Color(0xFF9AA1B4),
      suffixIconColor: const Color(0xFF9AA1B4),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFE4E8F6)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFE4E8F6)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: warnaUtama, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFE04242)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFE04242), width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: warnaUtama,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: warnaUtama),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      insetPadding: EdgeInsets.all(16),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: warnaUtama),
  );
}
