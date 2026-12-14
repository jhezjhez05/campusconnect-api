import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';

import 'announcements_screen.dart';
import 'events_screen.dart';
import 'schedule_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  int _unreadCount = 0;
  String _role = 'student';

  @override
  void initState() {
    super.initState();
    _loadRole();
    _loadUnreadCount();
  }

  Future<void> _loadRole() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString('user_data');
    if (userJson == null || !mounted) return;
    final user = jsonDecode(userJson) as Map<String, dynamic>;
    setState(() => _role = user['role']?.toString() ?? 'student');
  }

  // LOAD NOTIFICATION COUNT

  Future<void> _loadUnreadCount() async {
    try {
      final result = await ApiService().getNotifications();

      if (!mounted) return;

      setState(() {
        _unreadCount = result['unread_count'] as int;
      });
    } catch (_) {
      // Keep the current badge count if the API fails.
    }
  }

  // OPEN CONTENT SCREEN

  Future<void> _openScreen(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (ctx) => screen));

    if (!mounted) return;

    _loadUnreadCount();
  }

  // DASHBOARD

  Widget _buildDashboard() {
    return ListView(
      children: [
        Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            _role == 'admin'
              ? 'Administrator Dashboard'
              : _role == 'faculty'
              ? 'Staff Dashboard'
              : 'Student Dashboard',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
        ),

        // ANNOUNCEMENTS
        ListTile(
          leading: const Icon(Icons.announcement),

          title: const Text('Announcements'),

          subtitle: const Text('View campus announcements'),

          trailing: const Icon(Icons.chevron_right),

          onTap: () {
            _openScreen(const AnnouncementsScreen());
          },
        ),

        const Divider(),

        if (_role == 'admin')
          ListTile(
            leading: const Icon(Icons.manage_accounts_outlined, color: Color(0xFF1565C0)),
            title: const Text('User Accounts'),
            subtitle: const Text('Manage accounts and roles'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/admin/users'),
          ),

        if (_role == 'admin') const Divider(),

        // EVENTS
        ListTile(
          leading: const Icon(Icons.event),

          title: const Text('Events'),

          subtitle: const Text('View events and RSVP'),

          trailing: const Icon(Icons.chevron_right),

          onTap: () {
            _openScreen(const EventsScreen());
          },
        ),

        const Divider(),

        // SCHEDULE
        ListTile(
          leading: const Icon(Icons.calendar_today),

          title: const Text('Schedule'),

          subtitle: const Text('View weekly class schedule'),

          trailing: const Icon(Icons.chevron_right),

          onTap: () {
            _openScreen(const ScheduleScreen());
          },
        ),

        const Divider(),

        // NOTIFICATIONS
        ListTile(
          leading: Badge(
            isLabelVisible: _unreadCount > 0,

            label: Text('$_unreadCount'),

            child: const Icon(Icons.notifications),
          ),

          title: const Text('Notifications'),

          subtitle: Text('$_unreadCount unread notifications'),

          trailing: const Icon(Icons.chevron_right),

          onTap: () {
            _openScreen(
              NotificationsScreen(
                onNotificationRead: () {
                  if (!mounted) return;

                  setState(() {
                    _unreadCount = (_unreadCount - 1).clamp(0, 999).toInt();
                  });
                },
              ),
            );
          },
        ),

        const Divider(),

        // ==========================================
        // MODULE 15 — STUDENT MANAGEMENT
        // ==========================================
        if (_role == 'admin') ListTile(
          leading: const Icon(Icons.people_outline, color: Color(0xFF1565C0)),

          title: const Text('Student Management'),

          subtitle: const Text('Create, view, update and delete students'),

          trailing: const Icon(Icons.chevron_right),

          onTap: () {
            context.push('/students');
          },
        ),

        const Divider(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[_buildDashboard(), const ProfileScreen()];

    return Scaffold(
      appBar: _selectedIndex == 0
          ? AppBar(
              title: const Text('CampusConnect'),

              actions: [
                IconButton(
                  onPressed: _loadUnreadCount,

                  icon: const Icon(Icons.refresh),

                  tooltip: 'Refresh',
                ),
              ],
            )
          : null,

      body: screens[_selectedIndex],

      // BOTTOM NAVIGATION BAR
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,

        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });

          if (index == 0) {
            _loadUnreadCount();
          }
        },

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),

            selectedIcon: Icon(Icons.home),

            label: 'Home',
          ),

          NavigationDestination(
            icon: Icon(Icons.person_outline),

            selectedIcon: Icon(Icons.person),

            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
