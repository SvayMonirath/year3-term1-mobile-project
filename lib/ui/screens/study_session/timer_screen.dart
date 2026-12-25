import 'dart:async';

import 'package:flutter/material.dart';

import '../../../service/focus_service.dart';
import '../../../service/recommended_action.dart';
import 'result_screen.dart';

class TimerScreen extends StatefulWidget {
  final FocusService focusService;
  final RecommendedAction action;
  final VoidCallback onChanged;
  final int? breakMinutes;

  const TimerScreen({
    super.key,
    required this.focusService,
    required this.action,
    required this.onChanged,
    this.breakMinutes,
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
  bool isDialogOpen = false;

  bool get isBreak => widget.breakMinutes != null;

  @override
  void initState() {
    super.initState();
    final mins = widget.breakMinutes ?? widget.action.step.estimatedMinutes;
    totalSeconds = mins * 60;
    secondsLeft = totalSeconds;
    startTimer();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void startTimer() {
    if (secondsLeft <= 0) return;
    isRunning = true;
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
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
      startTimer();
    }
  }

  void addMinutes(int minutes) {
    if (isClosing) return;
    final change = minutes * 60;
    final nextLeft = secondsLeft + change;
    if (nextLeft < 60 || nextLeft > 480 * 60) return;
    setState(() {
      secondsLeft = nextLeft;
      if (totalSeconds + change < nextLeft) {
        totalSeconds = nextLeft;
      } else {
        totalSeconds = totalSeconds + change;
      }
    });
  }

  void resetTimer() {
    timer?.cancel();
    setState(() {
      secondsLeft = totalSeconds;
      isRunning = false;
    });
  }

  int getPassedSeconds() {
    final diff = totalSeconds - secondsLeft;
    if (diff < 0) return 0;
    return diff;
  }

  int getSpentMinutes() {
    final passedSeconds = getPassedSeconds();
    if (passedSeconds <= 0) return 1;
    final mins = (passedSeconds / 60).ceil();
    if (mins < 1) return 1;
    return mins;
  }

  void openResult(int mins, bool completedStep) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ResultScreen(
          focusService: widget.focusService,
          action: widget.action,
          minutesSpent: mins,
          completedStep: completedStep,
          onChanged: widget.onChanged,
        ),
      ),
    );
  }

  void markDone() {
    if (isClosing) return;
    isClosing = true;
    timer?.cancel();
    if (isBreak) {
      Navigator.pop(context);
      return;
    }
    final mins = getSpentMinutes();
    final session = widget.focusService.recordSessionAndCompleteStep(
      id: 'ss_${DateTime.now().microsecondsSinceEpoch}',
      courseId: widget.action.courseId,
      assignmentId: widget.action.assignmentId,
      stepId: widget.action.step.id,
      minutesSpent: mins,
    );
    session.completedStep = true;
    widget.onChanged();
    openResult(mins, true);
  }

  Future<void> onEndEarly() async {
    if (isClosing || isDialogOpen) return;
    if (isBreak) {
      isClosing = true;
      timer?.cancel();
      Navigator.pop(context);
      return;
    }
    final wasRunning = isRunning;
    if (wasRunning) {
      timer?.cancel();
      setState(() {
        isRunning = false;
      });
    }
    isDialogOpen = true;
    final passed = getPassedSeconds();
    if (passed < 10) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Stop timer?'),
          content: const Text(
            'Less than 10 seconds passed. Stop without saving?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep going'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Stop'),
            ),
          ],
        ),
      );
      isDialogOpen = false;
      if (!mounted) return;
      if (discard != true) {
        if (wasRunning && secondsLeft > 0) toggleTimer();
        return;
      }
      isClosing = true;
      timer?.cancel();
      Navigator.pop(context);
      return;
    }

    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End early?'),
        content: Text('Save ${getSpentMinutes()} min to history?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'cancel'),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'discard'),
            child: const Text('Discard'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, 'save'),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    isDialogOpen = false;
    if (!mounted) return;
    if (choice == null || choice == 'cancel') {
      if (wasRunning && secondsLeft > 0) toggleTimer();
      return;
    }
    isClosing = true;
    timer?.cancel();
    if (choice == 'discard') {
      Navigator.pop(context);
      return;
    }
    final mins = getSpentMinutes();
    final session = widget.focusService.recordStudySession(
      id: 'ss_${DateTime.now().microsecondsSinceEpoch}',
      courseId: widget.action.courseId,
      assignmentId: widget.action.assignmentId,
      stepId: widget.action.step.id,
      minutesSpent: mins,
    );
    session.endedEarly = true;
    widget.onChanged();
    openResult(mins, false);
  }

  String formatTime(int seconds) {
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    final minText = mins < 10 ? '0$mins' : '$mins';
    final secText = secs < 10 ? '0$secs' : '$secs';
    return '$minText:$secText';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isBreak ? 'Break' : 'Timer')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(isBreak ? 'Take a short break' : widget.action.courseName),
              if (!isBreak) ...[
                const SizedBox(height: 4),
                Text(widget.action.assignmentTitle),
                const SizedBox(height: 8),
                Text(
                  widget.action.step.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 32),
              Text(
                formatTime(secondsLeft),
                style: const TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => addMinutes(-5),
                    child: const Text('-5 min'),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: () => addMinutes(5),
                    child: const Text('+5 min'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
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
                    child: Text(isBreak ? 'End break' : 'Done'),
                  ),
                  if (!isBreak) ...[
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: onEndEarly,
                      child: const Text('Save and stop'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
