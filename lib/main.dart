import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'firebase_options.dart'; // created by `flutterfire configure`
import 'screens/opening_screen.dart';
import 'theme/app_colors.dart';
import 'screens/menu_screen.dart';
import 'services/session_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final savedId = await SessionService.load(); // null = not logged in yet
  runApp(CanteenApp(savedStudentId: savedId));
}

class CanteenApp extends StatelessWidget {
  const CanteenApp({super.key, this.savedStudentId});

  final String? savedStudentId;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Canteen Pre-Order',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        // Fun rounded font. Try GoogleFonts.baloo2TextTheme() or nunitoTextTheme()
        textTheme: GoogleFonts.fredokaTextTheme(),
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
        ),
      ),
            home: savedStudentId == null
          ? const OpeningScreen()
          : MenuScreen(studentId: savedStudentId!),
    );
  }
}
