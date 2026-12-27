import 'package:flutter/material.dart';

import '../../../model/assignment_step.dart';
import '../../../model/study_session.dart';
import '../../../service/focus_service.dart';
import '../../../service/recommended_action.dart';
import 'timer_screen.dart';

class ResultScreen extends StatefulWidget {
  final FocusService focusService;
  final RecommendedAction action;
  final int secondsSpent;
  final bool completedStep;
  final VoidCallback onChanged;

  const ResultScreen({
    super.key,
    required this.focusService,
    required this.action,
    required this.secondsSpent,
    required this.completedStep,
    required this.onChanged,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool isClosing = false;

  void openNext(RecommendedAction action, {int? breakMinutes}) {
    if (isClosing) return;
    isClosing = true;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => TimerScreen(
          focusService: widget.focusService,
          action: action,
          onChanged: widget.onChanged,
          breakMinutes: breakMinutes,
        ),
      ),
    );
  }

  Future<void> takeBreak(int minutes) async {
    if (isClosing) return;
    isClosing = true;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => TimerScreen(
          focusService: widget.focusService,
          action: widget.action,
          onChanged: widget.onChanged,
          breakMinutes: minutes,
        ),
      ),
    );
    if (mounted) isClosing = false;
  }

  void goBack() {
    if (isClosing) return;
    isClosing = true;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final assignment = widget.focusService.studyService.findAssignmentById(
      widget.action.assignmentId,
    );
    final assignmentDone =
        widget.completedStep && (assignment?.isCompleted ?? false);
    final nextStep = widget.completedStep
        ? widget.focusService.getNextSessionStep(
            courseId: widget.action.courseId,
            assignmentId: widget.action.assignmentId,
          )
        : widget.action;
    final breakMins =
        widget.focusService.studyService.profile.breakDurationMinutes;

    final heading = assignmentDone
        ? 'Assignment completed'
        : widget.completedStep
        ? 'Step completed'
        : 'Session ended';
    final completedTitle = assignmentDone
        ? widget.action.assignmentTitle
        : widget.action.step.title;

    return Scaffold(
      appBar: AppBar(title: const Text('Session done')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    widget.completedStep
                        ? Icons.check_circle_outline_rounded
                        : Icons.pause_circle_outline_rounded,
                    size: 48,
                    color: const Color(0xFF4C5931),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    heading,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    completedTitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${formatStudyTime(widget.secondsSpent)} logged',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF62625E)),
                  ),
                  ...[
                    const SizedBox(height: 24),
                    TextFormField(
                      initialValue: widget.action.step.studyNotes,
                      minLines: 2,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (value) {
                        setState(() {
                          widget.action.step.studyNotes = value;
                        });
                        widget.onChanged();
                      },
                      decoration: const InputDecoration(
                        labelText: 'Study notes (optional)',
                        hintText: 'Review or update your notes for this step',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                  if (widget.completedStep && nextStep != null) ...[
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: widget.action.step.studyNotes.trim().isEmpty
                          ? null
                          : () {
                              final note = widget.action.step.studyNotes.trim();
                              nextStep.step.sharedNotes[widget.action.step.id] =
                                  SharedStepNote(
                                    sourceTitle: widget.action.step.title,
                                    text: note,
                                  );
                              widget.onChanged();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Note copied to ${nextStep.step.title}',
                                  ),
                                ),
                              );
                            },
                      icon: const Icon(Icons.content_copy),
                      label: const Text('Copy note to next step'),
                    ),
                    const Text(
                      'Copies your note without changing the next step’s own notes. Copy again to update it.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 36),
                  if (nextStep != null) ...[
                    Text(
                      widget.completedStep
                          ? 'Up next'
                          : 'Pick up where you left off',
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(color: const Color(0xFF62625E)),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      nextStep.step.title,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => openNext(nextStep),
                      child: Text(
                        widget.completedStep
                            ? 'Next: ${nextStep.step.title}'
                            : 'Continue: ${nextStep.step.title}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (nextStep == null) ...[
                    ElevatedButton(
                      onPressed: goBack,
                      child: const Text('Back'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton.icon(
                    onPressed: () => takeBreak(breakMins),
                    icon: const Icon(Icons.free_breakfast_outlined),
                    label: Text('Take $breakMins min break'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF242424),
                      minimumSize: const Size(48, 48),
                    ),
                  ),
                  if (nextStep != null) ...[
                    const SizedBox(height: 8),
                    TextButton(onPressed: goBack, child: const Text('Back')),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
