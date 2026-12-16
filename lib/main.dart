// lib/main.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cubits/movimiento_cubit.dart';
import 'data/database.dart';
import 'data/sync_engine.dart';
import 'screens/home_screen.dart';
import 'screens/active_recall_screen.dart';

// Emulador Android: 10.0.2.2 | Celular físico: IP de la PC Windows
const kBaseUrl = 'http://192.168.199.112:5050/api/sync';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase();
  final engine = SyncEngine(db, kBaseUrl, prefs);
  runApp(TukiApp(db: db, engine: engine));
}

class TukiApp extends StatelessWidget {
  final AppDatabase db;
  final SyncEngine engine;

  const TukiApp({super.key, required this.db, required this.engine});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => MovimientoCubit(db, engine),
      child: MaterialApp(
        title: 'Tuki',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF181A20),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFFFCD535),
            secondary: Color(0xFF0ECB81),
            surface: Color(0xFF2B3139),
            error: Color(0xFFF6465D),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFF2B3139),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        home: const MainNavigation(),
      ),
    );
  }
}

// MENÚ INFERIOR
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const HomeScreen(),
    const ActiveRecallScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF181A20),
        selectedItemColor: const Color(0xFFFCD535),
        unselectedItemColor: Colors.grey,
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.wallet), label: 'Finanzas'),
          BottomNavigationBarItem(
            icon: Icon(Icons.psychology),
            label: 'Aprender',
          ),
        ],
      ),
    );
  }
}
