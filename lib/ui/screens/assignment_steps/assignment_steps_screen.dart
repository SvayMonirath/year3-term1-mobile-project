import 'package:flutter/material.dart';

import '../../widgets/delete_dialog.dart';

import '../../../model/assignment.dart';
import '../../../model/assignment_step.dart';
import '../../../model/course.dart';
import '../../../service/focus_service.dart';
import '../../../service/recommended_action.dart';
import '../../../service/study_service.dart';
import 'assignment_step_form.dart';
import '../study_session/timer_screen.dart';

class AssignmentStepsScreen extends StatefulWidget {
  final Course course;
  final Assignment assignment;
  final StudyService studyService;
  final FocusService focusService;
  final VoidCallback onChanged;

  const AssignmentStepsScreen({
    super.key,
    required this.course,
    required this.assignment,
    required this.studyService,
    required this.focusService,
    required this.onChanged,
  });

  @override
  State<AssignmentStepsScreen> createState() => _AssignmentStepsScreenState();
}

class _AssignmentStepsScreenState extends State<AssignmentStepsScreen> {
  Future<void> onAddStep() async {
    final newStep = await Navigator.push<AssignmentStep>(
      context,
      MaterialPageRoute(
        builder: (context) => AssignmentStepForm(
          defaultMinutes: widget.studyService.profile.stepDurationMinutes,
        ),
      ),
    );
    if (!mounted) return;
    if (newStep != null) {
      setState(() {
        if (widget.assignment.isCompleted) {
          widget.assignment.uncomplete();
        }
        widget.assignment.addStep(newStep);
      });
      widget.onChanged();
    }
  }

  Future<void> onEditStep(AssignmentStep step) async {
    final updated = await Navigator.push<AssignmentStep>(
      context,
      MaterialPageRoute(builder: (context) => AssignmentStepForm(step: step)),
    );
    if (!mounted) return;
    if (updated != null) {
      setState(() {});
      widget.onChanged();
    }
  }

  Future<bool> askDeleteStep(AssignmentStep step) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => DeleteDialog(
        title: 'Delete step?',
        message: 'Delete "${step.title}"?',
      ),
    );
    return confirmed == true;
  }

  void deleteStep(AssignmentStep step) {
    setState(() {
      widget.studyService.removeStepFromAssignment(
        assignmentId: widget.assignment.id,
        stepId: step.id,
      );
    });
    widget.onChanged();
  }

  Future<void> onDeleteStep(AssignmentStep step) async {
    final confirmed = await askDeleteStep(step);
    if (!mounted || !confirmed) return;
    deleteStep(step);
  }

  void moveStep(int oldIndex, int newIndex) {
    setState(() {
      final lastIndex = widget.assignment.steps.length - 1;
      widget.assignment.reorderStep(lastIndex - oldIndex, lastIndex - newIndex);
    });
    widget.onChanged();
  }

  void toggleStep(AssignmentStep step, bool isDone) {
    setState(() {
      if (isDone) {
        widget.studyService.completeStep(
          assignmentId: widget.assignment.id,
          stepId: step.id,
        );
      } else {
        widget.studyService.uncompleteStep(
          assignmentId: widget.assignment.id,
          stepId: step.id,
        );
      }
      widget.focusService.syncStepSessions(
        assignmentId: widget.assignment.id,
        stepId: step.id,
        isDone: isDone,
      );
    });
    widget.onChanged();
  }

  Future<void> startTimer(AssignmentStep step) async {
    final action = RecommendedAction(
      step: step,
      assignmentId: widget.assignment.id,
      assignmentTitle: widget.assignment.title,
      dueDate: widget.assignment.dueDate,
      courseId: widget.course.id,
      courseName: widget.course.name,
      courseColor: widget.course.color,
      priorityScore: 0,
    );
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TimerScreen(
          focusService: widget.focusService,
          action: action,
          onChanged: () {
            if (mounted) setState(() {});
            widget.onChanged();
          },
        ),
      ),
    );
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.assignment.steps;
    final notes = widget.assignment.notes;
    final completed = steps.where((step) => step.isCompleted).length;
    final nextStep = widget.assignment.pendingSteps.isEmpty
        ? null
        : widget.assignment.pendingSteps.first;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F8F6),
        foregroundColor: const Color(0xFF242424),
        title: Text(
          widget.assignment.title,
          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w600),
        ),
      ),
      bottomNavigationBar: nextStep == null
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => startTimer(nextStep),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Start focus'),
                ),
              ),
            ),
      body: ReorderableListView.builder(
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (notes.isNotEmpty) _AssignmentNotes(notes: notes),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Steps',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF242424),
                              ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: onAddStep,
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF303030),
                        ),
                        icon: const Icon(Icons.add),
                        label: const Text('Add step'),
                      ),
                    ],
                  ),
                  Text(
                    '$completed of ${steps.length} steps completed',
                    style: const TextStyle(color: Color(0xFF60605E)),
                  ),
                  if (steps.isEmpty) ...[
                    const SizedBox(height: 32),
                    const Text('No steps yet. Add a step to get started.'),
                  ] else ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Press and hold to reorder.',
                      style: TextStyle(color: Color(0xFF60605E)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        buildDefaultDragHandles: false,
        itemCount: steps.length,
        onReorderItem: moveStep,
        itemBuilder: (context, index) {
          final step = steps[steps.length - 1 - index];
          return ReorderableDelayedDragStartListener(
            key: ValueKey(step.id),
            index: index,
            child: Dismissible(
              key: ValueKey('dismiss_${step.id}'),
              direction: DismissDirection.endToStart,
              background: Container(
                color: Colors.red,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: const Icon(Icons.delete, color: Colors.white),
              ),
              confirmDismiss: (_) => askDeleteStep(step),
              onDismissed: (_) => deleteStep(step),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Color(0xFFE3E3DF))),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 0,
                    vertical: 6,
                  ),
                  leading: Checkbox(
                    value: step.isCompleted,
                    onChanged: (value) {
                      if (value != null) {
                        toggleStep(step, value);
                      }
                    },
                  ),
                  title: Text(
                    step.title,
                    style: TextStyle(
                      decoration: step.isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  subtitle: Text(
                    'Step ${steps.length - index} · ${step.estimatedMinutes} min',
                    style: const TextStyle(color: Color(0xFF60605E)),
                  ),
                  trailing: PopupMenuButton<String>(
                    tooltip: 'Step options',
                    onSelected: (value) {
                      if (value == 'edit') onEditStep(step);
                      if (value == 'delete') onDeleteStep(step);
                      if (value == 'copy_note' && nextStep != null) {
                        nextStep.sharedNotes[step.id] = SharedStepNote(
                          sourceTitle: step.title,
                          text: step.studyNotes.trim(),
                        );
                        widget.onChanged();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Note copied to ${nextStep.title}'),
                          ),
                        );
                      }
                      if (value == 'up' && index > 0) {
                        moveStep(index, index - 1);
                      }
                      if (value == 'down' && index < steps.length - 1) {
                        moveStep(index, index + 1);
                      }
                    },
                    itemBuilder: (context) => [
                      if (index > 0)
                        const PopupMenuItem(
                          value: 'up',
                          child: Text('Move up'),
                        ),
                      if (index < steps.length - 1)
                        const PopupMenuItem(
                          value: 'down',
                          child: Text('Move down'),
                        ),
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit step / review notes'),
                      ),
                      if (step.isCompleted &&
                          nextStep != null &&
                          step.studyNotes.trim().isNotEmpty)
                        const PopupMenuItem(
                          value: 'copy_note',
                          child: Text('Copy note to next step'),
                        ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AssignmentNotes extends StatefulWidget {
  const _AssignmentNotes({required this.notes});
  final String notes;

  @override
  State<_AssignmentNotes> createState() => _AssignmentNotesState();
}

class _AssignmentNotesState extends State<_AssignmentNotes> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final painter = TextPainter(
              text: TextSpan(text: widget.notes, style: style),
              maxLines: 4,
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
            )..layout(maxWidth: constraints.maxWidth);
            final hasMore = painter.didExceedMaxLines;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Notes',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.notes,
                  style: style,
                  maxLines: expanded ? null : 4,
                  overflow: expanded ? null : TextOverflow.ellipsis,
                ),
                if (hasMore)
                  TextButton(
                    onPressed: () => setState(() => expanded = !expanded),
                    child: Text(expanded ? 'Show less' : 'Show more'),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
