import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'core/services/local_storage_service.dart';
import 'core/services/database_service.dart';
import 'features/auth/screens/auth_wrapper.dart';
import 'features/settings/services/theme_service.dart';
import 'test_complete_cleanup.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize sqflite_common_ffi for desktop platforms
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Initialize services
  await LocalStorageService.instance.init();
  await DatabaseService.instance.database; // Initialize database

  // Load theme settings
  await ThemeService.instance.loadThemeSettings();

  // Ready for manual teacher creation
  // Future.delayed(const Duration(seconds: 3), () {
  //   completeLocalCleanup(); // Cleanup disabled - ready for new teacher
  // });

  runApp(const SchoolTeacherApp());
}

class SchoolTeacherApp extends StatelessWidget {
  const SchoolTeacherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeService>(create: (_) => ThemeService.instance),
      ],
      child: Consumer<ThemeService>(
        builder: (context, themeService, child) {
          return MaterialApp(
            title: 'EduSync Teacher',
            debugShowCheckedModeBanner: false,
            theme: themeService.lightTheme,
            darkTheme: themeService.darkTheme,
            themeMode: themeService.themeMode,
            home: const AuthWrapper(),
          );
        },
      ),
    );
  }
}