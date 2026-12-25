import 'package:flutter/material.dart';

import '../../widgets/delete_dialog.dart';
import '../../widgets/edit_delete_buttons.dart';

import '../../../model/assignment.dart';
import '../../../model/course.dart';
import '../../../service/focus_service.dart';
import '../../../service/study_service.dart';
import 'assignment_form.dart';
import '../assignment_steps/assignment_steps_screen.dart';

class AssignmentsScreen extends StatefulWidget {
  final Course course;
  final StudyService studyService;
  final FocusService focusService;
  final VoidCallback onChanged;

  const AssignmentsScreen({
    super.key,
    required this.course,
    required this.studyService,
    required this.focusService,
    required this.onChanged,
  });

  @override
  State<AssignmentsScreen> createState() => _AssignmentsScreenState();
}

class _AssignmentsScreenState extends State<AssignmentsScreen> {
  AssignmentFilter filter = AssignmentFilter.all;

  Future<void> onAddAssignment() async {
    final newAssignment = await Navigator.push<Assignment>(
      context,
      MaterialPageRoute(
        builder: (context) => AssignmentForm(courseId: widget.course.id),
      ),
    );
    if (!mounted) return;
    if (newAssignment != null) {
      setState(() {
        widget.studyService.createAssignmentForCourse(
          courseId: widget.course.id,
          assignmentId: newAssignment.id,
          title: newAssignment.title,
          dueDate: newAssignment.dueDate,
          type: newAssignment.type,
        );
      });
      widget.onChanged();
    }
  }

  Future<void> onEditAssignment(Assignment assignment) async {
    final updated = await Navigator.push<Assignment>(
      context,
      MaterialPageRoute(
        builder: (context) => AssignmentForm(
          courseId: widget.course.id,
          assignment: assignment,
        ),
      ),
    );
    if (!mounted) return;
    if (updated != null) {
      setState(() {});
      widget.onChanged();
    }
  }

  Future<void> onDeleteAssignment(Assignment assignment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => DeleteDialog(
        title: 'Delete assignment?',
        message: 'Delete "${assignment.title}" and its steps?',
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      widget.studyService.removeAssignmentFromCourse(
        courseId: widget.course.id,
        assignmentId: assignment.id,
      );
      widget.focusService.removeSessionsForAssignment(assignment.id);
    });
    widget.onChanged();
  }

  String formatDate(DateTime? date) {
    if (date == null) return 'no due date';
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final ranked = widget.focusService.rankAssignments(
      widget.course,
      filter: filter,
    );
    final items = ranked.items;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.course.name),
        actions: [
          IconButton(
            onPressed: onAddAssignment,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                const Text('Sort: '),
                const SizedBox(width: 8),
                DropdownButton<AssignmentFilter>(
                  value: filter,
                  items: AssignmentFilter.values.map((f) {
                    return DropdownMenuItem(value: f, child: Text(f.name));
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        filter = value;
                      });
                    }
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Text('No assignments yet. Tap + to add one.'),
                  )
                : ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final a = items[index];
                      final doneCount =
                          a.steps.where((s) => s.isCompleted).length;
                      final isDone = a.isCompleted ||
                          (a.steps.isNotEmpty && a.pendingSteps.isEmpty);
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: ListTile(
                          title: Text(
                            a.title,
                            style: TextStyle(
                              decoration: isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: Text(
                            '${a.type.name} | due ${formatDate(a.dueDate)} | $doneCount/${a.steps.length} steps',
                          ),
                          trailing: EditDeleteButtons(
                            onEdit: () => onEditAssignment(a),
                            onDelete: () => onDeleteAssignment(a),
                          ),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AssignmentStepsScreen(
                                  course: widget.course,
                                  assignment: a,
                                  studyService: widget.studyService,
                                  focusService: widget.focusService,
                                  onChanged: widget.onChanged,
                                ),
                              ),
                            );
                            if (!mounted) return;
                            setState(() {});
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
