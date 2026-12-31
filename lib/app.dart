// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'screens/about_screen.dart';
import 'screens/home_screen.dart';
import 'screens/kos_detail_screen.dart';
import 'screens/login_screen.dart';
import 'screens/my_kos_screen.dart';
import 'screens/register_screen.dart';

class KosFinderApp extends StatelessWidget {
  const KosFinderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KosFinder',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => HomeScreen(
              onTapKos: (kos) {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => KosDetailScreen(kos: kos),
                  ),
                );
              },
            ),
        '/login': (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
        '/my-kos': (_) => const MyKosScreen(),
        '/about': (_) => const AboutScreen(),
      },
    );
  }
}
