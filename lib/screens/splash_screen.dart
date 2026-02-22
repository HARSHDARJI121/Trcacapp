import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/screens/auth/login_screen.dart';
import 'package:frontend/screens/admin/admin_dashboard.dart';
import 'package:frontend/screens/teacher/teacher_dashboard.dart'; // Placeholder
import 'package:frontend/screens/student/student_dashboard.dart';
import 'package:flutter_animate/flutter_animate.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(const Duration(seconds: 3)); // Show splash for at least 3 seconds
    if (!mounted) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final isLoggedIn = await auth.tryAutoLogin();

    if (isLoggedIn) {
       _navigateBasedOnRole(auth.role);
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  void _navigateBasedOnRole(String? role) {
    // TODO: Implement actual navigation to dashboards
    if (role == 'admin') {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AdminDashboard()));
    } else if (role == 'teacher') {
       Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const TeacherDashboard()));
    } else {
       Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const StudentDashboard()));
       // Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const Scaffold(body: Center(child: Text("Student Dashboard"))))); 
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).primaryColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.school_rounded,
              size: 100,
              color: Colors.white,
            ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack),
            const SizedBox(height: 20),
            Text(
              'College Manager',
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    color: Colors.white,
                    fontSize: 32,
                  ),
            ).animate().fadeIn(delay: 500.ms).moveY(begin: 20, end: 0),
            const SizedBox(height: 10),
            const CircularProgressIndicator(
              color: Colors.white70,
            ).animate().fadeIn(delay: 1000.ms),
          ],
        ),
      ),
    );
  }
}
