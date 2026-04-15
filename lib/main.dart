import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/routes.dart';
import 'providers/user_provider.dart';
import 'screens/auth/welcome_screen.dart';
import 'services/firestore_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => UserProvider())],
      child: MaterialApp(
        title: 'VetLink Market',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A3C6E)),
          useMaterial3: true,
        ),
        initialRoute: '/',
        onGenerateRoute: (settings) {
          if (settings.name == '/') {
            return MaterialPageRoute(builder: (_) => const AuthWrapper());
          }
          final builder = AppRoutes.routes[settings.name];
          if (builder != null) {
            return MaterialPageRoute(builder: builder, settings: settings);
          }
          return MaterialPageRoute(builder: (_) => const AuthWrapper());
        },
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Still connecting
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFFEFF5F0),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'VetLink Market',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A3C6E),
                    ),
                  ),
                  SizedBox(height: 20),
                  CircularProgressIndicator(color: Color(0xFF1A3C6E)),
                ],
              ),
            ),
          );
        }

        // User is logged in
        if (snapshot.hasData && snapshot.data != null) {
          return FutureBuilder<Map<String, dynamic>?>(
            future: FirestoreService().getUserData(),
            builder: (context, userSnap) {
              if (userSnap.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  backgroundColor: Color(0xFFEFF5F0),
                  body: Center(
                    child: CircularProgressIndicator(color: Color(0xFF1A3C6E)),
                  ),
                );
              }

              if (userSnap.hasData && userSnap.data != null) {
                final role = userSnap.data!['role'] ?? '';
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  switch (role) {
                    case 'Pastoralist':
                      Navigator.pushReplacementNamed(
                        context,
                        AppRoutes.pastoralistDashboard,
                      );
                      break;
                    case 'Vet':
                      Navigator.pushReplacementNamed(
                        context,
                        AppRoutes.vetDashboard,
                      );
                      break;
                    case 'Buyer':
                      Navigator.pushReplacementNamed(
                        context,
                        AppRoutes.buyerDashboard,
                      );
                      break;
                    case 'Admin':
                      Navigator.pushReplacementNamed(
                        context,
                        AppRoutes.adminDashboard,
                      );
                      break;
                    default:
                      Navigator.pushReplacementNamed(
                        context,
                        AppRoutes.welcome,
                      );
                  }
                });
              }

              return const Scaffold(
                backgroundColor: Color(0xFFEFF5F0),
                body: Center(
                  child: CircularProgressIndicator(color: Color(0xFF1A3C6E)),
                ),
              );
            },
          );
        }

        // Not logged in — show welcome screen directly
        return const WelcomeScreen();
      },
    );
  }
}
