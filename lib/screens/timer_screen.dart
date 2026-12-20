import 'dart:async';

import 'package:flutter/material.dart';

import '../service/focus_service.dart';
import '../service/recommended_action.dart';

class TimerScreen extends StatefulWidget {
  final FocusService focusService;
  final RecommendedAction action;
  final VoidCallback onChanged;

  const TimerScreen({
    super.key,
    required this.focusService,
    required this.action,
    required this.onChanged,
  });

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  Timer? timer;
  late int totalSeconds;
  late int secondsLeft;
  bool isRunning = false;
  bool isClosing = false;

  @override
  void initState() {
    super.initState();
    totalSeconds = widget.action.step.estimatedMinutes * 60;
    secondsLeft = totalSeconds;
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void toggleTimer() {
    if (isRunning) {
      timer?.cancel();
      setState(() {
        isRunning = false;
      });
    } else {
      if (secondsLeft <= 0) return;
      setState(() {
        isRunning = true;
      });
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (secondsLeft <= 1) {
          timer?.cancel();
          setState(() {
            secondsLeft = 0;
            isRunning = false;
          });
        } else {
          setState(() {
            secondsLeft--;
          });
        }
      });
    }
  }

  void resetTimer() {
    timer?.cancel();
    setState(() {
      secondsLeft = totalSeconds;
      isRunning = false;
    });
  }

  int getSpentMinutes() {
    final elapsedSeconds = totalSeconds - secondsLeft;
    if (elapsedSeconds <= 0) return 1;
    final mins = (elapsedSeconds / 60).ceil();
    return mins < 1 ? 1 : mins;
  }

  void markDone() {
    if (isClosing) return;
    isClosing = true;
    timer?.cancel();
    final session = widget.focusService.recordSessionAndCompleteStep(
      id: 'ss_${DateTime.now().microsecondsSinceEpoch}',
      courseId: widget.action.courseId,
      assignmentId: widget.action.assignmentId,
      stepId: widget.action.step.id,
      minutesSpent: getSpentMinutes(),
    );
    session.completedStep = true;
    widget.onChanged();
    Navigator.pop(context);
  }

  void stopAndSave() {
    if (isClosing) return;
    isClosing = true;
    timer?.cancel();
    if (totalSeconds - secondsLeft > 0) {
      final session = widget.focusService.recordStudySession(
        id: 'ss_${DateTime.now().microsecondsSinceEpoch}',
        courseId: widget.action.courseId,
        assignmentId: widget.action.assignmentId,
        stepId: widget.action.step.id,
        minutesSpent: getSpentMinutes(),
      );
      session.endedEarly = true;
      widget.onChanged();
    }
    Navigator.pop(context);
  }

  String formatTime(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Timer')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(widget.action.courseName),
            const SizedBox(height: 4),
            Text(widget.action.assignmentTitle),
            const SizedBox(height: 8),
            Text(
              widget.action.step.title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 36),
            Text(
              formatTime(secondsLeft),
              style: const TextStyle(fontSize: 64, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 36),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: toggleTimer,
                  child: Text(isRunning ? 'Pause' : 'Start'),
                ),
                const SizedBox(width: 12),
                TextButton(
                  onPressed: resetTimer,
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: markDone,
                  child: const Text('Done'),
                ),
                const SizedBox(width: 12),
                TextButton(
                  onPressed: stopAndSave,
                  child: const Text('Save and stop'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
