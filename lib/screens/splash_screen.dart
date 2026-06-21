import 'package:flutter/material.dart';
import 'package:restaurante_flor_de_liz_pos/screens/login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {

  @override
  void initState() {
    super.initState();
    _irAlLogin();
  }

  Future<void> _irAlLogin() async {
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/img/logo_quantum_negro.png',
              width: 150,
              height: 150,
            ),

            const SizedBox(height: 30),

            const CircularProgressIndicator(
              color: Color(0xFFE4002B),
              strokeWidth: 3,
            ),

            const SizedBox(height: 20),

            const Text(
              "Cargando...",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF241015),
                fontSize: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}