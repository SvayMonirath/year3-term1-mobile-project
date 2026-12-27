import '../../widgets/deadline_text.dart';

import 'package:flutter/material.dart';

import '../../widgets/delete_dialog.dart';
import '../../widgets/course_progress.dart';
import '../../widgets/item_options.dart';
import '../../widgets/swipe_delete_background.dart';

import '../../../model/assignment.dart';
import '../../../model/course.dart';
import '../../../model/study_session.dart';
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
  bool showCompleted = false;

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
          notes: newAssignment.notes,
          dueDate: newAssignment.dueDate,
          hasDueTime: newAssignment.hasDueTime,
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
        builder: (context) =>
            AssignmentForm(courseId: widget.course.id, assignment: assignment),
      ),
    );
    if (!mounted) return;
    if (updated != null) {
      setState(() {});
      widget.onChanged();
    }
  }

  Future<bool> confirmDeleteAssignment(Assignment assignment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => DeleteDialog(
        title: 'Delete assignment?',
        message:
            'Delete "${assignment.title}", its steps, and saved study history?',
      ),
    );
    return confirmed == true;
  }

  void deleteAssignment(Assignment assignment) {
    setState(() {
      widget.studyService.removeAssignmentFromCourse(
        courseId: widget.course.id,
        assignmentId: assignment.id,
      );
      widget.focusService.removeSessionsForAssignment(assignment.id);
    });
    widget.onChanged();
  }

  Future<void> onDeleteAssignment(Assignment assignment) async {
    final confirmed = await confirmDeleteAssignment(assignment);
    if (!mounted || !confirmed) return;
    deleteAssignment(assignment);
  }

  @override
  Widget build(BuildContext context) {
    final progress = CourseProgress(widget.course);
    final ranked = widget.focusService.rankAssignments(
      widget.course,
      filter: filter,
    );
    final items = ranked.items
        .where((a) => !assignmentIsDone(a) || showCompleted)
        .toList();
    final textTheme = Theme.of(context).textTheme;
    final studySeconds = widget.focusService.getTotalStudySecondsForCourse(
      widget.course.id,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F8F6),
        foregroundColor: const Color(0xFF242424),
        title: Text(
          widget.course.name,
          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w600),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFE8EED6),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Course overview',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF242424),
                  ),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    const gap = 16.0;
                    final columns = constraints.maxWidth >= 440 ? 3 : 2;
                    final width =
                        (constraints.maxWidth - gap * (columns - 1)) / columns;
                    return Wrap(
                      spacing: gap,
                      runSpacing: 16,
                      children: [
                        SizedBox(
                          width: width,
                          child: _OverviewItem(
                            value: '${progress.active.length}',
                            label: 'Active assignments',
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: _OverviewItem(
                            value: '${progress.stepsLeft}',
                            label: 'Steps left',
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: _OverviewItem(
                            value: formatStudyTime(studySeconds),
                            label: 'Total study time',
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Text(
                'Assignments',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF303030),
                ),
                onPressed: onAddAssignment,
                icon: const Icon(Icons.add),
                label: const Text('Add assignment'),
              ),
            ],
          ),
          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DropdownButton<AssignmentFilter>(
                value: filter,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(
                    value: AssignmentFilter.all,
                    child: Text('All assignments'),
                  ),
                  DropdownMenuItem(
                    value: AssignmentFilter.priority,
                    child: Text('Priority'),
                  ),
                  DropdownMenuItem(
                    value: AssignmentFilter.easiest,
                    child: Text('Easiest'),
                  ),
                  DropdownMenuItem(
                    value: AssignmentFilter.hardest,
                    child: Text('Hardest'),
                  ),
                  DropdownMenuItem(
                    value: AssignmentFilter.dueSoon,
                    child: Text('Due soon'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => filter = value);
                },
              ),
              if (progress.completed.isNotEmpty)
                TextButton(
                  onPressed: () =>
                      setState(() => showCompleted = !showCompleted),
                  child: Text(
                    showCompleted
                        ? 'Hide completed'
                        : 'Show completed (${progress.completed.length})',
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.course.assignments.isEmpty
                        ? 'No assignments yet.'
                        : filter == AssignmentFilter.dueSoon
                        ? 'No assignments with a due date.'
                        : 'No active assignments.',
                  ),
                ],
              ),
            )
          else
            ...items.map((a) {
              final doneCount = a.steps.where((s) => s.isCompleted).length;
              final isDone = assignmentIsDone(a);
              return Dismissible(
                key: ValueKey('assignment_${a.id}'),
                direction: DismissDirection.endToStart,
                background: const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: SwipeDeleteBackground(),
                ),
                confirmDismiss: (_) => confirmDeleteAssignment(a),
                onDismissed: (_) => deleteAssignment(a),
                child: Card(
                  color: Colors.white,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    title: Text(
                      a.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF242424),
                        decoration: isDone ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${formatDeadline(context, a, now: DateTime.now())} · $doneCount/${a.steps.length} steps',
                          style: const TextStyle(
                            color: Color(0xFF60605E),
                            height: 1.4,
                          ),
                        ),
                        if (a.notes.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            a.notes,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xFF60605E)),
                          ),
                        ],
                      ],
                    ),
                    trailing: ItemOptions(
                      label: 'Assignment options',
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
                      if (mounted) setState(() {});
                    },
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _OverviewItem extends StatelessWidget {
  const _OverviewItem({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
