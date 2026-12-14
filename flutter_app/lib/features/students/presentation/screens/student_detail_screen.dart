import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/student_provider.dart';

import '../../domain/entities/student.dart';

// SINGLE STUDENT PROVIDER

final singleStudentProvider = Provider.autoDispose.family<Student?, int>((
  ref,
  id,
) {
  final students = ref.watch(studentListProvider).students;

  try {
    return students.firstWhere((s) => s.id == id);
  } catch (_) {
    return null;
  }
});

// STUDENT DETAIL SCREEN

class StudentDetailScreen extends ConsumerWidget {
  final int studentId;

  const StudentDetailScreen({super.key, required this.studentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(singleStudentProvider(studentId));

    final state = ref.watch(studentListProvider);

    // LOADING STATE

    if (student == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Student Details')),

        body: Center(
          child: state.isLoading
              ? const CircularProgressIndicator()
              : Text(state.error ?? 'Student not found.'),
        ),
      );
    }

    // STUDENT INFORMATION

    return Scaffold(
      appBar: AppBar(
        title: Text(student.name),

        actions: [
          IconButton(
            tooltip: 'Edit',

            icon: const Icon(Icons.edit_outlined),

            onPressed: () => context.push('/students/${student.id}/edit'),
          ),
        ],
      ),

      body: ListView(
        padding: const EdgeInsets.all(20),

        children: [
          // STUDENT AVATAR

          Center(
            child: CircleAvatar(
              radius: 48,

              backgroundColor: Theme.of(context).colorScheme.primaryContainer,

              child: Text(
                student.name.isEmpty ? '?' : student.name[0].toUpperCase(),

                style: TextStyle(
                  fontSize: 40,

                  color: Theme.of(context).colorScheme.onPrimaryContainer,

                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // STUDENT DETAIL CARD
          _DetailCard(student: student),
        ],
      ),
    );
  }
}

// STUDENT DETAIL CARD

class _DetailCard extends StatelessWidget {
  final Student student;

  const _DetailCard({required this.student});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          children: [
            _row(context, Icons.person_outline, 'Full Name', student.name),

            _row(context, Icons.email_outlined, 'Email', student.email),

            _row(context, Icons.school_outlined, 'Course', student.course),

            _row(
              context,
              Icons.format_list_numbered,
              'Year Level',
              'Year ${student.yearLevel}',
            ),

            _row(
              context,
              Icons.badge_outlined,
              'Student Number',
              student.studentNumber ?? '—',
            ),

            _row(
              context,
              Icons.calendar_today_outlined,
              'Enrolled',
              '${student.createdAt.year}-'
                  '${student.createdAt.month.toString().padLeft(2, "0")}-'
                  '${student.createdAt.day.toString().padLeft(2, "0")}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext ctx, IconData icon, String label, String value) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),

        child: Row(
          children: [
            Icon(icon, size: 20, color: Theme.of(ctx).colorScheme.primary),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    label,

                    style: Theme.of(ctx).textTheme.labelSmall
                        ?.copyWith(color: Colors.grey),
                  ),

                  Text(value, style: Theme.of(ctx).textTheme.bodyLarge),
                ],
              ),
            ),
          ],
        ),
      );
}
