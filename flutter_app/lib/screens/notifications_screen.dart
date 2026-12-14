import 'package:material_ui/material_ui.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../models/notification.dart';

class NotificationsScreen extends StatefulWidget {
  final VoidCallback? onNotificationRead;

  const NotificationsScreen({super.key, this.onNotificationRead});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _isLoading = true;
  String? _error;

  List<AppNotification> _notifications = [];

  int _unreadCount = 0;

  final Set<int> _reading = {};
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _loadRole();
    _loadNotifications();
  }

  Future<void> _loadRole() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString('user_data');
    if (encoded == null || !mounted) return;
    final user = jsonDecode(encoded) as Map<String, dynamic>;
    setState(() => _isAdmin = user['role'] == 'admin');
  }

  Future<void> _editNotification([AppNotification? notification]) async {
    final userId = TextEditingController(text: notification?.ownerId?.toString() ?? '');
    final title = TextEditingController(text: notification?.title ?? '');
    final message = TextEditingController(text: notification?.message ?? '');
    final formKey = GlobalKey<FormState>();
    var type = notification?.type ?? 'info';
    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(notification == null ? 'New Notification' : 'Edit Notification'),
          content: Form(
            key: formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(controller: userId, decoration: const InputDecoration(labelText: 'Recipient account ID'), keyboardType: TextInputType.number, validator: (v) => int.tryParse(v ?? '') == null ? 'Enter a valid account ID.' : null),
              TextFormField(controller: title, decoration: const InputDecoration(labelText: 'Title'), validator: (v) => v == null || v.trim().isEmpty ? 'Title is required.' : null),
              TextFormField(controller: message, decoration: const InputDecoration(labelText: 'Message'), maxLines: 3, validator: (v) => v == null || v.trim().isEmpty ? 'Message is required.' : null),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Type'),
                items: const ['info', 'warning', 'success', 'alert'].map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                onChanged: (value) => setDialogState(() => type = value ?? type),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(dialogContext, {'user_id': userId.text.trim(), 'title': title.text.trim(), 'message': message.text.trim(), 'type': type});
            }, child: const Text('Save')),
          ],
        ),
      ),
    );
    userId.dispose();
    title.dispose();
    message.dispose();
    if (values == null || !mounted) return;
    final data = <String, dynamic>{
      'user_id': int.parse(values['user_id']!),
      'title': values['title'],
      'message': values['message'],
      'type': values['type'],
    };
    try {
      if (notification == null) {
        await ApiService().createNotification(data);
      } else {
        await ApiService().updateNotification(notification.id, data);
      }
      await _loadNotifications();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e, 'Could not save notification.'))));
    }
  }

  Future<void> _deleteNotification(AppNotification notification) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Notification'),
        content: Text('Delete "${notification.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiService().deleteNotification(notification.id);
      await _loadNotifications();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e, 'Could not delete notification.'))));
    }
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await ApiService().getNotifications();

      final list = (result["notifications"] as List)
          .map((j) => AppNotification.fromJson(j))
          .toList();

      if (!mounted) return;

      setState(() {
        _notifications = list;
        _unreadCount = result["unread_count"] as int;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = apiError(e, "Could not load notifications.");

        _isLoading = false;
      });
    }
  }

  Future<void> _markAsRead(AppNotification n) async {
    if (n.isRead || _reading.contains(n.id)) return;

    _reading.add(n.id);

    try {
      await ApiService().markNotificationRead(n.id);

      if (!mounted) return;

      setState(() {
        final idx = _notifications.indexWhere((x) => x.id == n.id);

        if (idx != -1) {
          _notifications[idx] = AppNotification(
            id: n.id,
            title: n.title,
            message: n.message,
            type: n.type,
            isRead: true,
            readAt: DateTime.now().toIso8601String(),
            createdAt: n.createdAt,
            ownerId: n.ownerId,
          );

          _unreadCount = (_unreadCount - 1).clamp(0, 999).toInt();
        }
      });

      widget.onNotificationRead?.call();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(apiError(e, "Failed to mark as read."))),
      );
    } finally {
      _reading.remove(n.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Notifications")),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!),
              TextButton(
                onPressed: _loadNotifications,
                child: const Text("Retry"),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text("Notifications ($_unreadCount unread)"),
        actions: [if (_isAdmin) IconButton(onPressed: () => _editNotification(), icon: const Icon(Icons.add), tooltip: 'New notification')],
      ),
      body: _notifications.isEmpty
          ? const Center(child: Text("No notifications."))
          : ListView.builder(
              itemCount: _notifications.length,
              itemBuilder: (ctx, i) {
                final n = _notifications[i];

                return ListTile(
                  tileColor: n.isRead ? null : Colors.blue.shade50,

                  leading: Icon(
                    n.isRead
                        ? Icons.notifications_none
                        : Icons.notifications_active,
                    color: n.isRead ? Colors.grey : Colors.blue,
                  ),

                  title: Text(
                    n.title,
                    style: TextStyle(
                      fontWeight: n.isRead
                          ? FontWeight.normal
                          : FontWeight.bold,
                    ),
                  ),

                  subtitle: Text(
                    n.message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  trailing: PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'delete') _deleteNotification(n);
                      if (action == 'edit') _editNotification(n);
                    },
                    itemBuilder: (_) => [
                      if (_isAdmin) const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      const PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                    icon: n.isRead ? const Icon(Icons.more_vert) : const Icon(Icons.circle, color: Colors.blue, size: 10),
                  ),

                  onTap: () => _markAsRead(n),
                );
              },
            ),
    );
  }
}
