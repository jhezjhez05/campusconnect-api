import 'package:material_ui/material_ui.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../models/announcement.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  bool _isLoading = true;
  String? _error;
  List<Announcement> _announcements = [];
  String _role = 'student';
  int? _userId;

  @override
  void initState() {
    super.initState();
    _loadIdentity();
    _loadAnnouncements();
  }

  Future<void> _loadIdentity() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString('user_data');
    if (encoded == null || !mounted) return;
    final user = jsonDecode(encoded) as Map<String, dynamic>;
    setState(() {
      _role = user['role']?.toString() ?? 'student';
      _userId = user['id'] as int?;
    });
  }

  bool _canManage(Announcement announcement) =>
      _role == 'admin' || (_role == 'faculty' && announcement.ownerId == _userId);

  Future<void> _editAnnouncement([Announcement? announcement]) async {
    final title = TextEditingController(text: announcement?.title ?? '');
    final body = TextEditingController(text: announcement?.body ?? '');
    final category = TextEditingController(text: announcement?.category ?? 'general');
    final formKey = GlobalKey<FormState>();
    final values = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(announcement == null ? 'New Announcement' : 'Edit Announcement'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(controller: title, decoration: const InputDecoration(labelText: 'Title'), validator: (v) => v == null || v.trim().isEmpty ? 'Title is required.' : null),
              TextFormField(controller: body, decoration: const InputDecoration(labelText: 'Message'), maxLines: 4, validator: (v) => v == null || v.trim().isEmpty ? 'Message is required.' : null),
              TextFormField(controller: category, decoration: const InputDecoration(labelText: 'Category'), validator: (v) => v == null || v.trim().isEmpty ? 'Category is required.' : null),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            if (formKey.currentState!.validate()) Navigator.pop(dialogContext, [title.text.trim(), body.text.trim(), category.text.trim()]);
          }, child: const Text('Save')),
        ],
      ),
    );
    title.dispose();
    body.dispose();
    category.dispose();
    if (values == null || !mounted) return;
    try {
      final data = {'title': values[0], 'body': values[1], 'category': values[2]};
      if (announcement == null) {
        await ApiService().createAnnouncement(data);
      } else {
        await ApiService().updateAnnouncement(announcement.id, data);
      }
      await _loadAnnouncements();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e, 'Could not save announcement.'))));
    }
  }

  Future<void> _deleteAnnouncement(Announcement announcement) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Announcement'),
        content: Text('Delete "${announcement.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiService().deleteAnnouncement(announcement.id);
      await _loadAnnouncements();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e, 'Could not delete announcement.'))));
    }
  }

  Future<void> _loadAnnouncements() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await ApiService().getAnnouncements();

      if (!mounted) return;

      setState(() {
        _announcements = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = apiError(e, "Could not load announcements.");
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Announcements")),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!),
              TextButton(
                onPressed: _loadAnnouncements,
                child: const Text("Retry"),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Announcements"),
        actions: [if (_role != 'student') IconButton(onPressed: () => _editAnnouncement(), icon: const Icon(Icons.add), tooltip: 'New announcement')],
      ),
      body: RefreshIndicator(
        onRefresh: _loadAnnouncements,
        child: _announcements.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text("No announcements available.")),
                  ),
                ],
              )
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(8),
                itemCount: _announcements.length,
                itemBuilder: (ctx, i) {
                  final a = _announcements[i];

                  return Card(
                    elevation: a.isPinned ? 3 : 1,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: a.priority == "high"
                            ? Colors.red.shade100
                            : Colors.blue.shade100,
                        child: Icon(
                          a.isPinned ? Icons.push_pin : Icons.announcement,
                          color: a.priority == "high"
                              ? Colors.red
                              : Colors.blue,
                        ),
                      ),
                      title: Text(
                        a.title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 4,
                            children: [
                              Chip(label: Text(a.category)),
                              if (a.isPinned) const Chip(label: Text("Pinned")),
                            ],
                          ),
                        ],
                      ),
                      trailing: _canManage(a)
                          ? PopupMenuButton<String>(
                              onSelected: (action) => action == 'edit' ? _editAnnouncement(a) : _deleteAnnouncement(a),
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'edit', child: Text('Edit')),
                                PopupMenuItem(value: 'delete', child: Text('Delete')),
                              ],
                            )
                          : Text(
                              a.createdAt.length >= 10 ? a.createdAt.substring(0, 10) : a.createdAt,
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
