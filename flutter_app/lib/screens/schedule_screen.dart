import 'package:material_ui/material_ui.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../models/schedule.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen>
    with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  String? _error;

  ScheduleData? _schedule;
  TabController? _tabController;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _loadRole();
    _loadSchedule();
  }

  Future<void> _loadRole() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString('user_data');
    if (encoded == null || !mounted) return;
    final user = jsonDecode(encoded) as Map<String, dynamic>;
    setState(() => _isAdmin = user['role'] == 'admin');
  }

  Future<void> _editSchedule([Map<String, dynamic>? schedule]) async {
    final userId = TextEditingController(text: schedule?['user_id']?.toString() ?? '');
    final code = TextEditingController(text: schedule?['subject_code']?.toString() ?? '');
    final subject = TextEditingController(text: schedule?['subject_name']?.toString() ?? '');
    final instructor = TextEditingController(text: schedule?['instructor']?.toString() ?? '');
    final room = TextEditingController(text: schedule?['room']?.toString() ?? '');
    final start = TextEditingController(text: schedule?['time_start']?.toString() ?? '09:00:00');
    final end = TextEditingController(text: schedule?['time_end']?.toString() ?? '10:00:00');
    final units = TextEditingController(text: schedule?['units']?.toString() ?? '3');
    final section = TextEditingController(text: schedule?['section']?.toString() ?? '');
    final schoolYear = TextEditingController(text: schedule?['school_year']?.toString() ?? '2025-2026');
    final semester = TextEditingController(text: schedule?['semester']?.toString() ?? '1st');
    final key = GlobalKey<FormState>();
    var day = schedule?['day']?.toString() ?? 'Monday';
    var type = schedule?['type']?.toString() ?? 'Lecture';
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(schedule == null ? 'Add Schedule' : 'Edit Schedule'),
          content: Form(
            key: key,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (final entry in <(TextEditingController, String)>[(userId, 'Student account ID'), (code, 'Subject code'), (subject, 'Subject name'), (instructor, 'Instructor'), (room, 'Room'), (start, 'Start time (HH:MM:SS)'), (end, 'End time (HH:MM:SS)'), (units, 'Units'), (section, 'Section'), (schoolYear, 'School year'), (semester, 'Semester')])
                  TextFormField(controller: entry.$1, decoration: InputDecoration(labelText: entry.$2), validator: (value) => entry.$1 == section && (value == null || value.isEmpty) ? null : value == null || value.trim().isEmpty ? '${entry.$2} is required.' : null),
                DropdownButtonFormField<String>(
                  initialValue: day,
                  decoration: const InputDecoration(labelText: 'Day'),
                  items: const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'].map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                  onChanged: (value) => setDialogState(() => day = value ?? day),
                ),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Class type'),
                  items: const ['Lecture', 'Laboratory', 'Lecture/Laboratory'].map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                  onChanged: (value) => setDialogState(() => type = value ?? type),
                ),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(onPressed: () {
              if (!key.currentState!.validate()) return;
              Navigator.pop(dialogContext, {
                'user_id': int.tryParse(userId.text) ?? 0,
                'subject_code': code.text.trim(), 'subject_name': subject.text.trim(),
                'instructor': instructor.text.trim(), 'room': room.text.trim(),
                'time_start': start.text.trim(), 'time_end': end.text.trim(),
                'units': int.tryParse(units.text) ?? 0, 'section': section.text.trim(),
                'school_year': schoolYear.text.trim(), 'semester': semester.text.trim(),
                'day': day, 'type': type,
              });
            }, child: const Text('Save')),
          ],
        ),
      ),
    );
    for (final controller in [userId, code, subject, instructor, room, start, end, units, section, schoolYear, semester]) {
      controller.dispose();
    }
    if (values == null || !mounted) return;
    try {
      if (schedule == null) {
        await ApiService().createSchedule(values);
      } else {
        await ApiService().updateSchedule(schedule['id'] as int, values);
      }
      await _loadSchedule();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e, 'Could not save schedule.'))));
    }
  }

  Future<void> _deleteSchedule(Map<String, dynamic> schedule) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Schedule Entry'),
        content: Text('Delete ${schedule['subject_code']} from the schedule?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiService().deleteSchedule(schedule['id'] as int);
      await _loadSchedule();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e, 'Could not delete schedule.'))));
    }
  }

  Future<void> _loadSchedule() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await ApiService().getSchedule();

      if (!mounted) return;

      setState(() {
        _schedule = data;
        _isLoading = false;

        if (data.weeklySchedule.isNotEmpty) {
          _tabController = TabController(
            length: data.weeklySchedule.length,
            vsync: this,
            initialIndex: _getTodayIndex(data.weeklySchedule),
          );
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = apiError(e, "Could not load schedule.");

        _isLoading = false;
      });
    }
  }

  int _getTodayIndex(List<DaySchedule> days) {
    final today = [
      "Monday",
      "Tuesday",
      "Wednesday",
      "Thursday",
      "Friday",
      "Saturday",
      "Sunday",
    ][DateTime.now().weekday - 1];

    final idx = days.indexWhere((d) => d.day == today);

    return idx == -1 ? 0 : idx;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Schedule")),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!),
              TextButton(onPressed: _loadSchedule, child: const Text("Retry")),
            ],
          ),
        ),
      );
    }

    if (_schedule == null || _schedule!.weeklySchedule.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text("Schedule")),
        body: const Center(child: Text("No schedule data.")),
      );
    }

    final days = _schedule!.weeklySchedule;
    final summary = _schedule!.summary;

    return Scaffold(
      appBar: AppBar(
        title: Text("Schedule — ${_schedule!.student["name"]}"),
        actions: [if (_isAdmin) IconButton(onPressed: () => _editSchedule(), icon: const Icon(Icons.add), tooltip: 'Add schedule')],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: days
              .map(
                (d) => Tab(
                  text: d.day.length >= 3 ? d.day.substring(0, 3) : d.day,
                ),
              )
              .toList(),
        ),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            color: Colors.blue.shade50,
            child: Text(
              "${summary["total_subjects"]} subjects · "
              "${summary["total_units"]} units · "
              "${summary["school_year"]} "
              "${summary["semester"]} Sem",
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: days.map((day) => _buildDayView(day)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayView(DaySchedule day) {
    if (day.classes.isEmpty) {
      return const Center(child: Text("No classes on this day."));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: day.classes.length,
      itemBuilder: (ctx, i) {
        final c = day.classes[i];
        final code = c["subject_code"].toString();

        return Card(
          child: ListTile(
            leading: CircleAvatar(
              child: Text(code.length >= 2 ? code.substring(0, 2) : code),
            ),
            title: Text((c["subject_name"] ?? c["subject_code"]).toString()),
            subtitle: Text(
              "${c["room"]} · "
              "${c["time_start"]}-${c["time_end"]}",
            ),
            trailing: _isAdmin
                ? PopupMenuButton<String>(
                    onSelected: (action) => action == 'edit' ? _editSchedule(c) : _deleteSchedule(c),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  )
                : Text((c["instructor"] ?? "").toString()),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }
}
