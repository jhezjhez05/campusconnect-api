import 'package:material_ui/material_ui.dart';

import '../services/api_service.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final users = await ApiService().getUsers(search: _searchController.text.trim());
      if (!mounted) return;
      setState(() {
        _users = users;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = apiError(e, 'Could not load user accounts.');
        _loading = false;
      });
    }
  }

  Future<void> _editUser([Map<String, dynamic>? user]) async {
    final name = TextEditingController(text: user?['name']?.toString() ?? '');
    final email = TextEditingController(text: user?['email']?.toString() ?? '');
    final password = TextEditingController();
    final studentId = TextEditingController(text: user?['student_id']?.toString() ?? '');
    final key = GlobalKey<FormState>();
    var role = user?['role']?.toString() ?? 'student';
    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(user == null ? 'Create Account' : 'Edit Account'),
          content: Form(
            key: key,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Name'), validator: (v) => v == null || v.trim().isEmpty ? 'Name is required.' : null),
                TextFormField(controller: email, decoration: const InputDecoration(labelText: 'Email'), keyboardType: TextInputType.emailAddress, validator: (v) => v == null || !v.contains('@') ? 'Enter a valid email.' : null),
                TextFormField(controller: password, decoration: InputDecoration(labelText: user == null ? 'Password' : 'New password'), obscureText: true, validator: (v) => user == null && (v == null || v.length < 8) ? 'Use at least 8 characters.' : null),
                TextFormField(controller: studentId, decoration: const InputDecoration(labelText: 'Student ID')),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: const [
                    DropdownMenuItem(value: 'student', child: Text('Student')),
                    DropdownMenuItem(value: 'faculty', child: Text('Staff / Faculty')),
                    DropdownMenuItem(value: 'admin', child: Text('Administrator')),
                  ],
                  onChanged: (value) => setDialogState(() => role = value ?? role),
                ),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(onPressed: () {
              if (!key.currentState!.validate()) return;
              Navigator.pop(dialogContext, {
                'name': name.text.trim(),
                'email': email.text.trim(),
                'password': password.text,
                'student_id': studentId.text.trim(),
                'role': role,
              });
            }, child: const Text('Save')),
          ],
        ),
      ),
    );
    for (final controller in [name, email, password, studentId]) {
      controller.dispose();
    }
    if (values == null || !mounted) return;
    final data = <String, dynamic>{
      'name': values['name'],
      'email': values['email'],
      'student_id': values['student_id'],
      'role': values['role'],
      if (values['password']!.isNotEmpty) 'password': values['password'],
    };
    try {
      if (user == null) {
        await ApiService().createUser(data);
      } else {
        await ApiService().updateUser(user['id'] as int, data);
      }
      await _loadUsers();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e, 'Could not save account.'))));
    }
  }

  Future<void> _deleteUser(Map<String, dynamic> user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Account'),
        content: Text('Delete the account for ${user['name']}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiService().deleteUser(user['id'] as int);
      await _loadUsers();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e, 'Could not delete account.'))));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('User Accounts'),
      actions: [IconButton(onPressed: () => _editUser(), icon: const Icon(Icons.person_add_alt_1), tooltip: 'Create account')],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: SearchBar(
            controller: _searchController,
            hintText: 'Search name, email or student ID',
            onChanged: (_) => _loadUsers(),
            trailing: [
              if (_searchController.text.isNotEmpty)
                IconButton(icon: const Icon(Icons.clear), onPressed: () {
                  _searchController.clear();
                  _loadUsers();
                }),
            ],
          ),
        ),
      ),
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!), TextButton(onPressed: _loadUsers, child: const Text('Retry'))]))
            : RefreshIndicator(
                onRefresh: _loadUsers,
                child: _users.isEmpty
                    ? const Center(child: Text('No user accounts found.'))
                    : ListView.separated(
                        itemCount: _users.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final user = _users[index];
                          return ListTile(
                            leading: CircleAvatar(child: Text(user['name'].toString().isEmpty ? '?' : user['name'].toString()[0].toUpperCase())),
                            title: Text(user['name'].toString()),
                            subtitle: Text('${user['email']} · ${user['role']}'),
                            trailing: PopupMenuButton<String>(
                              onSelected: (action) => action == 'edit' ? _editUser(user) : _deleteUser(user),
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'edit', child: Text('Edit')),
                                PopupMenuItem(value: 'delete', child: Text('Delete')),
                              ],
                            ),
                          );
                        },
                      ),
              ),
  );
}