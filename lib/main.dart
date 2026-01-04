import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_page.dart';
import 'create_home_page.dart';
import 'home_dashboard_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  bool loggedIn = prefs.getBool("loggedIn") ?? false;
  Map<String, dynamic> homes = jsonDecode(prefs.getString("homes") ?? "{}");
  String? currentHome = prefs.getString("currentHome");

  runApp(MyApp(
    loggedIn: loggedIn,
    homes: homes,
    currentHome: currentHome,
  ));
}

class MyApp extends StatelessWidget {
  final bool loggedIn;
  final Map<String, dynamic> homes;
  final String? currentHome;

  const MyApp({
    super.key,
    required this.loggedIn,
    required this.homes,
    this.currentHome,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        scaffoldBackgroundColor: Colors.blue[50],
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: Colors.black87),
          titleLarge: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueAccent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      home: !loggedIn
          ? const LoginPage()
          : homes.isNotEmpty
          ? HomeDashboardPage(
        homeName: currentHome ?? homes.keys.first,
      )
          : const CreateHomePage(),
    );
  }
}
