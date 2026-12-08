import 'package:flutter/material.dart';

import 'data/receipt_database.dart';
import 'screens/history_screen.dart';
import 'screens/receipt_form_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ReceiptDatabase.instance.database;
  runApp(const ReceiptCopyApp());
}

class ReceiptCopyApp extends StatelessWidget {
  const ReceiptCopyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Struk Salinan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B5B)),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(isDense: true),
      ),
      home: const ReceiptHomePage(),
    );
  }
}

class ReceiptHomePage extends StatefulWidget {
  const ReceiptHomePage({super.key});

  @override
  State<ReceiptHomePage> createState() => _ReceiptHomePageState();
}

class _ReceiptHomePageState extends State<ReceiptHomePage> {
  int _selectedIndex = 0;
  int _refreshVersion = 0;

  void _onSaved() => setState(() => _refreshVersion++);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cetak Ulang Struk')),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          ReceiptFormScreen(onSaved: _onSaved),
          HistoryScreen(key: ValueKey('history-$_refreshVersion')),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.edit_note), label: 'Input Struk'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
        ],
      ),
    );
  }
}
