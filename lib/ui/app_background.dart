import 'package:flutter/material.dart';

class AppBackground extends StatelessWidget {
  final Widget child;

  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFFEAF4FB),
        image: DecorationImage(
          image: AssetImage('assets/images/app_bg.jpeg'),
          fit: BoxFit.cover,
        ),
      ),
      child: child,
    );
  }
}