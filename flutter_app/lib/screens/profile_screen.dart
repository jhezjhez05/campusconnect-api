import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../services/auth_service.dart';
import '../services/api_service.dart' show apiError;

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _user;

  bool _isEditing = false;
  bool _isSaving = false;
  bool _isLoggingOut = false;

  String? _error;

  final _nameController = TextEditingController();
  final _studentIdController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _studentIdController.dispose();
    super.dispose();
  }

  // LOAD USER PROFILE

  Future<void> _loadUser() async {
    setState(() => _error = null);

    try {
      final cached = await AuthService().getCachedUser();

      if (cached != null && mounted) {
        _applyUser(cached);
      }

      final fresh = await AuthService().getMe();

      if (!mounted) return;

      if (_isEditing) {
        setState(() => _user = fresh);
      } else {
        _applyUser(fresh);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = apiError(e, 'Could not load profile.');
      });
    }
  }

  void _applyUser(Map<String, dynamic> user) {
    setState(() {
      _user = user;

      _nameController.text = user['name']?.toString() ?? '';

      _studentIdController.text = user['student_id']?.toString() ?? '';
    });
  }

  // SAVE PROFILE

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() {
        _error = 'Name is required.';
      });

      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final updated = await AuthService().updateProfile(
        name: _nameController.text.trim(),
        studentId: _studentIdController.text.trim(),
      );

      if (!mounted) return;

      _applyUser(updated);

      setState(() => _isEditing = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = apiError(e, 'Update failed.');
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // CANCEL EDITING

  void _cancelEditing() {
    final user = _user;

    if (user != null) {
      _applyUser(user);
    }

    setState(() {
      _isEditing = false;
      _error = null;
    });
  }

  // LOGOUT

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);

    try {
      await AuthService().logout();

      if (!mounted) return;

      context.go('/login');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Could not clear the local session.';
        _isLoggingOut = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _user?['name']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          if (_user != null && !_isEditing && !_isLoggingOut)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                setState(() => _isEditing = true);
              },
            ),

          if (_isEditing)
            TextButton(
              onPressed: _isSaving || _isLoggingOut ? null : _saveProfile,
              child: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),

          if (_isEditing)
            TextButton(
              onPressed: _isSaving || _isLoggingOut ? null : _cancelEditing,
              child: const Text('Cancel'),
            ),
        ],
      ),

      body: _user == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!),
                        TextButton(
                          onPressed: _loadUser,
                          child: const Text('Retry'),
                        ),
                        TextButton(
                          onPressed: _isLoggingOut ? null : _handleLogout,
                          child: const Text('Sign Out'),
                        ),
                      ],
                    ),
            )
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Column(
                    children: [
                      // PROFILE AVATAR

                      CircleAvatar(
                        radius: 48,
                        backgroundColor: const Color(0xFF1565C0),
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: const TextStyle(
                            fontSize: 40,
                            color: Colors.white,
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        _user!['role']?.toString() ?? 'student',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // ERROR MESSAGE
                      if (_error != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _error!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),

                      // NAME
                      TextFormField(
                        controller: _nameController,
                        enabled: _isEditing && !_isSaving && !_isLoggingOut,
                        decoration: const InputDecoration(
                          labelText: 'Name',
                          prefixIcon: Icon(Icons.person_outline),
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // EMAIL — READ ONLY
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(),
                          enabled: false,
                        ),
                        child: Text(_user!['email']?.toString() ?? ''),
                      ),

                      const SizedBox(height: 14),

                      // STUDENT ID
                      TextFormField(
                        controller: _studentIdController,
                        enabled: _isEditing && !_isSaving && !_isLoggingOut,
                        decoration: const InputDecoration(
                          labelText: 'Student ID',
                          prefixIcon: Icon(Icons.badge_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // SIGN OUT BUTTON
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _isSaving || _isLoggingOut
                              ? null
                              : _handleLogout,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red),
                          ),
                          icon: const Icon(Icons.logout),
                          label: Text(
                            _isLoggingOut ? 'Signing out...' : 'Sign Out',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
