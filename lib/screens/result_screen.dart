import 'package:flutter/material.dart';

import '../service/focus_service.dart';
import '../service/recommended_action.dart';
import 'timer_screen.dart';

class ResultScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final nextStep = focusService.getNextSessionStep(
      courseId: action.courseId,
      assignmentId: action.assignmentId,
    );
    final breakMins = focusService.studyService.profile.breakDurationMinutes;

    return Scaffold(
      appBar: AppBar(title: const Text('Session done')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              completedStep ? 'Step completed' : 'Ended early',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(action.step.title, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              '$minutesSpent min logged',
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 28),
            if (nextStep != null)
              ElevatedButton(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => TimerScreen(
                        focusService: focusService,
                        action: nextStep,
                        onChanged: onChanged,
                      ),
                    ),
                  );
                },
                child: Text('Next: ${nextStep.step.title}'),
              ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TimerScreen(
                      focusService: focusService,
                      action: action,
                      onChanged: onChanged,
                      breakMinutes: breakMins,
                    ),
                  ),
                );
              },
              child: Text('Take $breakMins min break'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back'),
            ),
          ],
        ),
      ),
    );
  }
}
