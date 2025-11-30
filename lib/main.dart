import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:project_iwaq/screen/home_screen.dart';
import 'package:project_iwaq/screen/login_screen.dart';
import 'package:project_iwaq/services/auth_services.dart';
import 'package:project_iwaq/services/data_services.dart'; 
import 'package:project_iwaq/services/mqtt_services.dart';
import 'package:project_iwaq/widget/session_guard.dart';

// Pastikan file ini ada di folder lib/. Jika error merah, jalankan 'flutterfire configure'
import 'firebase_options.dart'; 

void main() async {
  // PERBAIKAN: Gunakan WidgetsFlutterBinding
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    print("Error initializing Firebase: $e");
  }
  
  runApp(
    MultiProvider(
      providers: [
        // Auth Service (Firebase Login)
        ChangeNotifierProvider(create: (_) => AuthService()),
        
        // Data Service (Histori MySQL - API)
        Provider(create: (_) => DataService()), 
        
        // MQTT Service (Live Data - HiveMQ)
        Provider(create: (_) => MqttService()),

        StreamProvider<User?>.value(
          value: AuthService().user,
          initialData: null,
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'iWAQ Monitoring',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'Inter', 
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<User?>(context);

    if (user == null) {
      return const LoginScreen();
    } else {
      return SessionGuard(
        child: const HomeScreen(),
      );
    }
  }
}