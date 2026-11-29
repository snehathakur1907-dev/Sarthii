import 'package:flutter/material.dart';

/// Root widget of the Sarthi app.
///
/// This is the starting point only. Theme, routes and screens will be added
/// in `lib/theme`, `lib/routes` and `lib/screens`.
class SarthiApp extends StatelessWidget {
  const SarthiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sarthi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFEBA13F)),
        useMaterial3: true,
      ),
      home: const Scaffold(
        body: Center(
          child: Text(
            'Sarthi',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
