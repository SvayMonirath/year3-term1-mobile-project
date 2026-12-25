import 'package:flutter/material.dart';

import '../../../service/focus_service.dart';
import '../../../service/recommended_action.dart';
import 'timer_screen.dart';

class ResultScreen extends StatefulWidget {
  final FocusService focusService;
  final RecommendedAction action;
  final int minutesSpent;
  final bool completedStep;
  final VoidCallback onChanged;

  const ResultScreen({
    super.key,
    required this.focusService,
    required this.action,
    required this.minutesSpent,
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

  void goBack() {
    if (isClosing) return;
    isClosing = true;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final nextStep = widget.focusService.getNextSessionStep(
      courseId: widget.action.courseId,
      assignmentId: widget.action.assignmentId,
    );
    final breakMins =
        widget.focusService.studyService.profile.breakDurationMinutes;

    return Scaffold(
      appBar: AppBar(title: const Text('Session done')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.completedStep ? 'Step completed' : 'Ended early',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(widget.action.step.title, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                '${widget.minutesSpent} min logged',
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 28),
              if (nextStep != null)
                ElevatedButton(
                  onPressed: () => openNext(nextStep),
                  child: Text('Next: ${nextStep.step.title}'),
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () =>
                    openNext(widget.action, breakMinutes: breakMins),
                child: Text('Take $breakMins min break'),
              ),
              const SizedBox(height: 8),
              TextButton(onPressed: goBack, child: const Text('Back')),
            ],
          ),
        ),
      ),
    );
  }
}
