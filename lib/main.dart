import 'package:flutter/material.dart';
import 'ui/connection_screen.dart';

void main() {
  runApp(const NeerDrishtiyApp());
}

class NeerDrishtiyApp extends StatelessWidget {
  const NeerDrishtiyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NeerDrishtiy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const ConnectionScreen(),
    );
  }
}
