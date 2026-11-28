import 'package:flutter/material.dart';
import 'booking_form_page.dart';

void main() => runApp(const PrettyResortApp());

class PrettyResortApp extends StatelessWidget {
  const PrettyResortApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'The Pretty Resort',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.purpleAccent,
          secondary: Colors.pinkAccent,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.75),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: const BookingFormPage(),
    );
  }
}