import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

// EXISTING MODULE 14 SCREENS

import '../screens/splash_screen.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../screens/home_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/user_management_screen.dart';

// MODULE 15 SCREENS

import '../features/students/presentation/screens/student_list_screen.dart';
import '../features/students/presentation/screens/student_form_screen.dart';
import '../features/students/presentation/screens/student_detail_screen.dart';

import '../features/students/presentation/providers/student_provider.dart';
import '../features/students/domain/entities/student.dart';

final navigatorKey = GlobalKey<NavigatorState>();

// APPLICATION ROUTER

final appRouter = GoRouter(
  navigatorKey: navigatorKey,

  initialLocation: '/splash',

  // PROTECT AUTHENTICATED ROUTES
  redirect: (context, state) async {
    final path = state.uri.path;

    final isPublicRoute =
        path == '/splash' || path == '/login' || path == '/register';

    if (isPublicRoute) {
      return null;
    }

    final prefs = await SharedPreferences.getInstance();

    final token = prefs.getString('auth_token');

    if (token == null || token.isEmpty) {
      return '/login';
    }

    if (path == '/students' || path.startsWith('/students/')) {
      final userJson = prefs.getString('user_data');
      final user = userJson == null
          ? null
          : jsonDecode(userJson) as Map<String, dynamic>;
      if (user?['role'] != 'admin') {
        return '/home';
      }
    }

    if (path == '/admin/users') {
      final userJson = prefs.getString('user_data');
      final user = userJson == null
          ? null
          : jsonDecode(userJson) as Map<String, dynamic>;
      if (user?['role'] != 'admin') return '/home';
    }

    return null;
  },

  routes: [
    // SPLASH

    GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),

    // LOGIN
    GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),

    // REGISTER
    GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),

    // HOME DASHBOARD
    GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),

    // PROFILE
    GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
    GoRoute(path: '/admin/users', builder: (_, _) => const UserManagementScreen()),

    // MODULE 15 - STUDENT MANAGEMENT
    GoRoute(
      path: '/students',

      builder: (_, _) => const StudentListScreen(),

      routes: [
        // CREATE STUDENT

        GoRoute(path: 'create', builder: (_, _) => const StudentFormScreen()),

        // STUDENT DETAILS
        GoRoute(
          path: ':id',

          builder: (context, state) {
            final id = int.parse(state.pathParameters['id']!);

            return StudentDetailScreen(studentId: id);
          },

          routes: [
            // EDIT STUDENT

            GoRoute(
              path: 'edit',

              builder: (context, state) {
                final id = int.parse(state.pathParameters['id']!);

                return Consumer(
                  builder: (context, ref, child) {
                    final listState = ref.watch(studentListProvider);

                    Student? student;

                    for (final s in listState.students) {
                      if (s.id == id) {
                        student = s;
                        break;
                      }
                    }

                    if (student == null) {
                      return Scaffold(
                        appBar: AppBar(title: const Text('Edit Student')),

                        body: Center(
                          child: listState.isLoading
                              ? const CircularProgressIndicator()
                              : Text(listState.error ?? 'Student not found.'),
                        ),
                      );
                    }

                    return StudentFormScreen(student: student);
                  },
                );
              },
            ),
          ],
        ),
      ],
    ),
  ],
);

// RIVERPOD ROUTER PROVIDER

final routerProvider = Provider<GoRouter>((ref) {
  return appRouter;
});
