import 'package:material_ui/material_ui.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';

import '../services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    final prefs = await SharedPreferences.getInstance();

    final token = prefs.getString('auth_token');

    // NO TOKEN — GO TO LOGIN

    if (token == null || token.isEmpty) {
      _goTo('/login');
      return;
    }

    // CHECK EXISTING TOKEN

    try {
      await AuthService().getMe(redirectOnUnauthorized: false);

      _goTo('/home');
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await AuthService().clearAuthData();

        _goTo('/login');
      } else {
        if (!mounted) return;

        setState(() {
          _error = 'Cannot connect to server.';
        });
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'Could not restore session.';
      });
    }
  }

  // GOROUTER NAVIGATION — MODULE 15

  void _goTo(String route) {
    if (!mounted) return;

    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            const Icon(Icons.school, size: 80, color: Color(0xFF1565C0)),

            const SizedBox(height: 16),

            const Text(
              'CampusConnect',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1565C0),
              ),
            ),

            const SizedBox(height: 48),

            if (_error == null)
              const CircularProgressIndicator()
            else ...[
              Text(_error!, style: const TextStyle(color: Colors.grey)),

              const SizedBox(height: 16),

              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _error = null;
                  });

                  _checkAuthStatus();
                },

                icon: const Icon(Icons.refresh),

                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
