import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app_theme.dart';
import 'models/review_model.dart';
import 'models/user_model.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/auth_service.dart';
import 'services/hive_boxes.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  Hive.registerAdapter(ReviewModelAdapter());
  Hive.registerAdapter(UserModelAdapter());

  await Hive.openBox<UserModel>(HiveBoxes.users);
  await Hive.openBox(HiveBoxes.session);
  await Hive.openBox<ReviewModel>(HiveBoxes.reviews);
  await Hive.openBox(HiveBoxes.settings);

  runApp(const FoodMapApp());
}

class FoodMapApp extends StatelessWidget {
  const FoodMapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Box<dynamic>>(
      valueListenable: Hive.box(HiveBoxes.settings).listenable(),
      builder: (BuildContext context, Box<dynamic> _, __) {
        return MaterialApp(
          title: 'FoodMap',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: SettingsService.getThemeMode(),
          home: AuthService.isLoggedIn() ? const MainShell() : const LoginScreen(),
        );
      },
    );
  }
}
