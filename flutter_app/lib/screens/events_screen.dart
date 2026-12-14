import 'package:material_ui/material_ui.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../models/event.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  bool _isLoading = true;
  String? _error;

  List<Event> _events = [];
  final Set<int> _rsvpInProgress = {};
  String _role = 'student';
  int? _userId;

  @override
  void initState() {
    super.initState();
    _loadIdentity();
    _loadEvents();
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

  bool _canManage(Event event) =>
      _role == 'admin' || (_role == 'faculty' && event.ownerId == _userId);

  Future<void> _editEvent([Event? event]) async {
    final title = TextEditingController(text: event?.title ?? '');
    final description = TextEditingController(text: event?.description ?? '');
    final location = TextEditingController(text: event?.location ?? '');
    final date = TextEditingController(text: event?.date ?? DateTime.now().toIso8601String().substring(0, 10));
    final start = TextEditingController(text: event?.timeStart ?? '09:00:00');
    final end = TextEditingController(text: '17:00:00');
    final category = TextEditingController(text: event?.category ?? 'general');
    final capacity = TextEditingController(text: event?.capacity.toString() ?? '100');
    final formKey = GlobalKey<FormState>();
    final values = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(event == null ? 'New Event' : 'Edit Event'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final entry in <(TextEditingController, String)>[(title, 'Title'), (description, 'Description'), (location, 'Location'), (date, 'Date (YYYY-MM-DD)'), (start, 'Start (HH:MM:SS)'), (end, 'End (HH:MM:SS)'), (category, 'Category'), (capacity, 'Capacity')])
                TextFormField(
                  controller: entry.$1,
                  decoration: InputDecoration(labelText: entry.$2),
                  maxLines: entry.$2 == 'Description' ? 3 : 1,
                  keyboardType: entry.$2 == 'Capacity' ? TextInputType.number : TextInputType.text,
                  validator: (value) => value == null || value.trim().isEmpty ? '${entry.$2} is required.' : null,
                ),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            if (formKey.currentState!.validate()) Navigator.pop(dialogContext, [title.text.trim(), description.text.trim(), location.text.trim(), date.text.trim(), start.text.trim(), end.text.trim(), category.text.trim(), capacity.text.trim()]);
          }, child: const Text('Save')),
        ],
      ),
    );
    for (final controller in [title, description, location, date, start, end, category, capacity]) {
      controller.dispose();
    }
    if (values == null || !mounted) return;
    try {
      final data = {
        'title': values[0], 'description': values[1], 'location': values[2],
        'date': values[3], 'time_start': values[4], 'time_end': values[5],
        'category': values[6], 'capacity': int.tryParse(values[7]) ?? 0,
      };
      if (event == null) {
        await ApiService().createEvent(data);
      } else {
        await ApiService().updateEvent(event.id, data);
      }
      await _loadEvents();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e, 'Could not save event.'))));
    }
  }

  Future<void> _deleteEvent(Event event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Event'),
        content: Text('Delete "${event.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiService().deleteEvent(event.id);
      await _loadEvents();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e, 'Could not delete event.'))));
    }
  }

  Future<void> _loadEvents() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await ApiService().getEvents();

      if (!mounted) return;

      setState(() {
        _events = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = apiError(e, "Could not load events.");
        _isLoading = false;
      });
    }
  }

  Future<void> _rsvp(Event event) async {
    setState(() {
      _rsvpInProgress.add(event.id);
    });

    try {
      await ApiService().rsvpToEvent(event.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("RSVP confirmed for ${event.title}!")),
      );

      await _loadEvents();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(apiError(e, "RSVP failed."))));
    } finally {
      if (mounted) {
        setState(() {
          _rsvpInProgress.remove(event.id);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Events")),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!),
              TextButton(onPressed: _loadEvents, child: const Text("Retry")),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Events"),
        actions: [if (_role != 'student') IconButton(onPressed: () => _editEvent(), icon: const Icon(Icons.add), tooltip: 'New event')],
      ),
      body: RefreshIndicator(
        onRefresh: _loadEvents,
        child: _events.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text("No upcoming events.")),
                  ),
                ],
              )
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: _events.length,
                itemBuilder: (ctx, i) {
                  final e = _events[i];

                  final inProgress = _rsvpInProgress.contains(e.id);

                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            e.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today,
                                size: 14,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text(e.date),
                              const SizedBox(width: 12),
                              const Icon(
                                Icons.location_on,
                                size: 14,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  e.location,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text("${e.rsvpCount}/${e.capacity} RSVPs"),
                              const Spacer(),
                              if (_canManage(e))
                                PopupMenuButton<String>(
                                  onSelected: (action) => action == 'edit' ? _editEvent(e) : _deleteEvent(e),
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                                  ],
                                ),
                              if (e.isFull)
                                const Chip(label: Text("Full"))
                              else
                                ElevatedButton(
                                  onPressed: inProgress ? null : () => _rsvp(e),
                                  child: inProgress
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Text("RSVP"),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
