import 'package:flutter/material.dart';

import '../model/assignment.dart';
import '../model/assignment_step.dart';
import '../model/course.dart';
import '../service/focus_service.dart';
import '../service/recommended_action.dart';
import '../service/study_service.dart';
import 'step_form.dart';
import 'timer_screen.dart';

class StepsScreen extends StatefulWidget {
  final Course course;
  final Assignment assignment;
  final StudyService studyService;
  final FocusService focusService;
  final VoidCallback onChanged;

  const StepsScreen({
    super.key,
    required this.course,
    required this.assignment,
    required this.studyService,
    required this.focusService,
    required this.onChanged,
  });

  @override
  State<StepsScreen> createState() => _StepsScreenState();
}

class _StepsScreenState extends State<StepsScreen> {
  Future<void> onAddStep() async {
    final newStep = await Navigator.push<AssignmentStep>(
      context,
      MaterialPageRoute(
        builder: (context) => StepForm(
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
      MaterialPageRoute(builder: (context) => StepForm(step: step)),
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
      builder: (context) => AlertDialog(
        title: const Text('Delete step?'),
        content: Text('Delete "${step.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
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
      widget.assignment.reorderStep(oldIndex, newIndex);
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
      widget.focusService.syncStepSessions(stepId: step.id, isDone: isDone);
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
          onChanged: widget.onChanged,
        ),
      ),
    );
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.assignment.steps;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.assignment.title),
        actions: [
          IconButton(onPressed: onAddStep, icon: const Icon(Icons.add)),
        ],
      ),
      body: steps.isEmpty
          ? const Center(child: Text('No steps yet. Tap + to add one.'))
          : ReorderableListView.builder(
              buildDefaultDragHandles: false,
              itemCount: steps.length,
              onReorderItem: moveStep,
              itemBuilder: (context, index) {
                final step = steps[index];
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
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    confirmDismiss: (_) => askDeleteStep(step),
                    onDismissed: (_) => deleteStep(step),
                    child: Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: ListTile(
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
                        subtitle: Text('${step.estimatedMinutes} min'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!step.isCompleted)
                              IconButton(
                                icon: const Icon(Icons.play_arrow),
                                onPressed: () => startTimer(step),
                              ),
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () => onEditStep(step),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => onDeleteStep(step),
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
