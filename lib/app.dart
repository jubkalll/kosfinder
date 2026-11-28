// ignore: deprecated_member_use
import 'package:flutter/material.dart';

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
        '/': (_) => const _PlaceholderHome(),
      },
    );
  }
}

/// Scaffold kosong sementara — akan diganti oleh HomeScreen di task berikutnya.
class _PlaceholderHome extends StatelessWidget {
  const _PlaceholderHome();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KosFinder')),
      body: const Center(child: Text('Selamat datang di KosFinder')),
    );
  }
}
