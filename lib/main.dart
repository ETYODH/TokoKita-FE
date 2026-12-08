import 'package:flutter/material.dart';
import 'screens/landing_screen.dart';
import 'config/theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TokoKita',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: LandingScreen(),
    );
  }
}
