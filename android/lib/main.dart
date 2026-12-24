import 'package:flutter/material.dart';

void main() => runApp(const SDLiteApp());

class SDLiteApp extends StatelessWidget {
  const SDLiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF123E31);
    return MaterialApp(
      title: 'SD Lite',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: green),
        scaffoldBackgroundColor: const Color(0xFFF4F1E9),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.forum_rounded, size: 72, color: green),
                  SizedBox(height: 16),
                  Text('SD Lite', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('تواصل يجمعنا'),
                  SizedBox(height: 20),
                  Text('نسخة تأسيسية قيد التطوير', textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
