import 'package:flutter/material.dart';
import 'app.dart';
import 'core/theme/app_theme_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final initialTheme = await AppThemeController.loadSavedThemeMode();
  runApp(WebAdminApp(initialThemeMode: initialTheme));
}
