import 'package:flutter/material.dart';
import 'package:my_carrefour/views/acceuil_picker_page.dart';
import 'package:my_carrefour/views/acceuil_scanner_page.dart';
import 'package:my_carrefour/views/order_sorting_page.dart';
import 'package:my_carrefour/views/sign_in_page.dart';
import 'package:my_carrefour/views/sign_up_page.dart';
import 'package:my_carrefour/views/scanner_page.dart';
import 'package:my_carrefour/views/picker_page.dart';
import 'package:my_carrefour/views/splash_screen.dart';
import 'package:my_carrefour/views/role_selection_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_carrefour/services/auth_storage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  var token = prefs.getString('token');

  if (token == null) {
    final restored = await AuthStorage().restoreAuthToPrefs();
    if (restored) {
      token = prefs.getString('token');
    }
  } else {
    final userId = prefs.getString('userId');
    final userName = prefs.getString('userName');
    if (userId != null) {
      await AuthStorage().saveAuthData(token, userId, userName: userName);
    }
  }

  runApp(MyApp(initialRoute: '/splash'));
}

class MyApp extends StatelessWidget {
  final String initialRoute;

  const MyApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Carrefour',
      debugShowCheckedModeBanner: false,
      initialRoute: initialRoute,
      routes: {
        '/splash':
            (context) => SplashScreen(),
        '/role-selection': (context) => RoleSelectionPage(),
        '/signin': (context) => SignInPage(),
        '/signup': (context) => SignUpPage(),
        '/login': (context) => SignInPage(),
        '/home': (context) => HomePage(),
        '/employescanner': (context) => AcceuilScannerPage(),
        '/employepicker': (context) => AcceuilPickerPage(),
        '/scanner': (context) => ScannerPage(),
        '/picker': (context) => PickerPage(),
        '/order-sorting': (context) => OrderSortingPage(pickedItems: []),
      },
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Client Home')),
      body: const Center(child: Text('Welcome to the Client Home Page!')),
    );
  }
}
