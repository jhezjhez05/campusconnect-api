import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/student_provider.dart';
import '../../domain/entities/student.dart';

import '../../../../shared/widgets/loading_shimmer.dart';
import '../../../../shared/widgets/empty_state.dart';

class StudentListScreen extends ConsumerStatefulWidget {
  const StudentListScreen({super.key});

  @override
  ConsumerState<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends ConsumerState<StudentListScreen> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();

    _scrollCtrl.addListener(_onScroll);
  }

  // INFINITE SCROLL

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      ref.read(studentListProvider.notifier).loadMore();
    }
  }

  // SEARCH STUDENTS

  void _onSearch(String value) {
    ref.read(studentSearchProvider.notifier).state = value;

    ref.read(studentListProvider.notifier).fetchStudents(search: value);
  }

  // CONFIRM DELETE

  Future<void> _confirmDelete(Student student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Student'),

        content: Text(
          'Remove ${student.name}? '
          'This cannot be undone.',
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),

          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await ref.read(studentListProvider.notifier).deleteStudent(student.id);

        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('${student.name} deleted.')));
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to delete student.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  // BUILD STUDENT LIST UI

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(studentListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),

        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),

          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),

            child: SearchBar(
              controller: _searchCtrl,

              hintText: 'Search by name, email, course...',

              onChanged: _onSearch,

              trailing: [
                if (_searchCtrl.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear),

                    onPressed: () {
                      _searchCtrl.clear();
                      _onSearch('');
                    },
                  ),
              ],
            ),
          ),
        ),
      ),

      body: RefreshIndicator(
        onRefresh: () => ref
            .read(studentListProvider.notifier)
            .fetchStudents(search: _searchCtrl.text),

        child: Builder(
          builder: (context) {
            // LOADING STATE

            if (state.isLoading) {
              return const LoadingShimmer();
            }

            // ERROR STATE

            if (state.error != null && state.students.isEmpty) {
              return EmptyState(
                icon: Icons.cloud_off,

                title: 'Could not load students',

                subtitle: state.error!,

                action: TextButton(
                  onPressed: () => ref
                      .read(studentListProvider.notifier)
                      .fetchStudents(search: _searchCtrl.text),

                  child: const Text('Retry'),
                ),
              );
            }

            // EMPTY STATE

            if (state.students.isEmpty) {
              return EmptyState(
                icon: Icons.school_outlined,

                title: _searchCtrl.text.isEmpty
                    ? 'No students yet'
                    : 'No matching students',

                subtitle: _searchCtrl.text.isEmpty
                    ? 'Tap + to add the first student.'
                    : 'Try another search keyword.',
              );
            }

            // STUDENT LIST

            return Column(
              children: [
                // TOTAL COUNT

                Container(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,

                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),

                  alignment: Alignment.centerLeft,

                  child: Text(
                    '${state.total} student'
                    '${state.total == 1 ? "" : "s"}',

                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),

                // LIST VIEW
                Expanded(
                  child: ListView.separated(
                    controller: _scrollCtrl,

                    physics: const AlwaysScrollableScrollPhysics(),

                    itemCount:
                        state.students.length + (state.isLoadingMore ? 1 : 0),

                    separatorBuilder: (_, _) => const Divider(height: 1),

                    itemBuilder: (ctx, i) {
                      // PAGINATION LOADING

                      if (i == state.students.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),

                          child: Center(child: CircularProgressIndicator()),
                        );
                      }

                      final s = state.students[i];

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Theme.of(ctx)
                              .colorScheme
                              .primaryContainer,

                          child: Text(
                            s.name.isEmpty ? '?' : s.name[0].toUpperCase(),
                          ),
                        ),

                        title: Text(
                          s.name,

                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),

                        subtitle: Text('${s.course} · Year ${s.yearLevel}'),

                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,

                          children: [
                            // EDIT BUTTON

                            IconButton(
                              tooltip: 'Edit',

                              icon: const Icon(Icons.edit_outlined),

                              onPressed: () =>
                                  context.push('/students/${s.id}/edit'),
                            ),

                            // DELETE BUTTON
                            IconButton(
                              tooltip: 'Delete',

                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),

                              onPressed: () => _confirmDelete(s),
                            ),
                          ],
                        ),

                        // VIEW STUDENT DETAILS
                        onTap: () => context.push('/students/${s.id}'),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),

      // ADD STUDENT BUTTON
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/students/create'),

        icon: const Icon(Icons.add),

        label: const Text('Add Student'),
      ),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();

    super.dispose();
  }
}
