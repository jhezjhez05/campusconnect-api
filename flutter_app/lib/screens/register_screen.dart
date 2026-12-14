import 'package:material_ui/material_ui.dart';
import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';

import '../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _studentIdController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  Map<String, String?> _fieldErrors = {};
  String? _generalError;

  @override
  void dispose() {
    for (final controller in [
      _nameController,
      _emailController,
      _passwordController,
      _confirmController,
      _studentIdController,
    ]) {
      controller.dispose();
    }

    super.dispose();
  }

  Future<void> _handleRegister() async {
    setState(() {
      _fieldErrors = {};
      _generalError = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      await AuthService().register(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,

        studentId: _studentIdController.text.trim().isNotEmpty
            ? _studentIdController.text.trim()
            : null,
      );

      if (!mounted) return;

      context.go('/home');
    } on DioException catch (e) {
      if (!mounted) return;

      final data = e.response?.data;

      if (e.response?.statusCode == 422) {
        final raw = data is Map ? data['errors'] as Map? ?? {} : {};

        setState(() {
          _fieldErrors = raw.map(
            (key, value) => MapEntry(
              key.toString(),
              value is List && value.isNotEmpty
                  ? value.first.toString()
                  : value.toString(),
            ),
          );
        });
      } else if (e.type == DioExceptionType.connectionError) {
        setState(() {
          _generalError = 'Cannot connect to server.';
        });
      } else {
        setState(() {
          _generalError = data is Map
              ? data['message']?.toString() ?? 'Registration failed.'
              : 'Registration failed.';
        });
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _generalError = 'Registration failed.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // REUSABLE FORM FIELD

  Widget _field({
    required TextEditingController ctrl,
    required String label,
    IconData? icon,
    bool obscure = false,
    VoidCallback? toggleObscure,
    TextInputType type = TextInputType.text,
    String? Function(String?)? validator,
    String? serverError,
  }) {
    return TextFormField(
      controller: ctrl,
      obscureText: obscure,
      keyboardType: type,

      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
        errorText: serverError,

        suffixIcon: toggleObscure != null
            ? IconButton(
                icon: Icon(
                  obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: toggleObscure,
              )
            : null,
      ),

      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),

            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),

              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // GENERAL ERROR

                  if (_generalError != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),

                      margin: const EdgeInsets.only(bottom: 16),

                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),

                      child: Text(
                        _generalError!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),

                  // REGISTRATION FORM
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        // NAME

                        _field(
                          ctrl: _nameController,
                          label: 'Name',
                          icon: Icons.person_outline,

                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Name is required';
                            }

                            return null;
                          },

                          serverError: _fieldErrors['name'],
                        ),

                        const SizedBox(height: 14),

                        // EMAIL
                        _field(
                          ctrl: _emailController,
                          label: 'Email',
                          icon: Icons.email_outlined,
                          type: TextInputType.emailAddress,

                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Email is required';
                            }

                            if (!value.contains('@')) {
                              return 'Enter a valid email';
                            }

                            return null;
                          },

                          serverError: _fieldErrors['email'],
                        ),

                        const SizedBox(height: 14),

                        // PASSWORD
                        _field(
                          ctrl: _passwordController,
                          label: 'Password',
                          icon: Icons.lock_outlined,

                          obscure: _obscurePassword,

                          toggleObscure: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },

                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Password is required';
                            }

                            if (value.length < 8) {
                              return 'Minimum 8 characters';
                            }

                            return null;
                          },

                          serverError: _fieldErrors['password'],
                        ),

                        const SizedBox(height: 14),

                        // CONFIRM PASSWORD
                        _field(
                          ctrl: _confirmController,
                          label: 'Confirm Password',
                          icon: Icons.lock_outlined,

                          obscure: _obscureConfirm,

                          toggleObscure: () {
                            setState(() {
                              _obscureConfirm = !_obscureConfirm;
                            });
                          },

                          validator: (value) {
                            if (value != _passwordController.text) {
                              return 'Passwords do not match';
                            }

                            return null;
                          },

                          serverError: _fieldErrors['password_confirmation'],
                        ),

                        const SizedBox(height: 14),

                        // STUDENT ID
                        _field(
                          ctrl: _studentIdController,
                          label: 'Student ID (optional)',
                          icon: Icons.badge_outlined,

                          serverError: _fieldErrors['student_id'],
                        ),

                        const SizedBox(height: 24),

                        // CREATE ACCOUNT BUTTON
                        SizedBox(
                          width: double.infinity,
                          height: 48,

                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _handleRegister,

                            child: _isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,

                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Create Account',
                                    style: TextStyle(fontSize: 16),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // BACK TO LOGIN
                  // BACK TO LOGIN
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Already have an account?'),

                      TextButton(
                        onPressed: _isLoading
                            ? null
                            : () {
                                context.go('/login');
                              },

                        child: const Text('Log In'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
