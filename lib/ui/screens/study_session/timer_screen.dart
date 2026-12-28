import 'dart:async';

import 'package:flutter/material.dart';

import '../../../service/focus_service.dart';
import '../../../service/recommended_action.dart';
import '../../../model/study_session.dart';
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
  int elapsedSeconds = 0;

  bool get isBreak => widget.breakMinutes != null;

  Future<void> openNotes() async {
    final controller = TextEditingController(
      text: widget.action.step.studyNotes,
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Study notes',
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Your notes',
                  hintText: 'Write what you want to remember',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: const Text('Save notes'),
              ),
            ],
          ),
        ),
      ),
    );
    widget.action.step.studyNotes = controller.text.trim();
    controller.dispose();
    widget.onChanged();
  }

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
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        if (secondsLeft > 0) {
          secondsLeft--;
          elapsedSeconds++;
        }
        if (secondsLeft == 0) {
          timer?.cancel();
          isRunning = false;
        }
      });
    });
  }

  void toggleTimer() {
    if (isRunning) {
      timer?.cancel();
      setState(() => isRunning = false);
    } else if (secondsLeft > 0) {
      setState(startTimer);
    }
  }

  void addMinutes(int minutes) {
    final nextLeft = secondsLeft + minutes * 60;
    if (nextLeft < 60) return;
    setState(() {
      secondsLeft = nextLeft;
      totalSeconds = totalSeconds + minutes * 60;
      if (totalSeconds < secondsLeft) totalSeconds = secondsLeft;
    });
  }

  void resetTimer() {
    timer?.cancel();
    setState(() {
      secondsLeft = totalSeconds;
      isRunning = false;
    });
  }

  void openResult(int seconds, bool completedStep) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ResultScreen(
          focusService: widget.focusService,
          action: widget.action,
          secondsSpent: seconds,
          completedStep: completedStep,
          onChanged: widget.onChanged,
        ),
      ),
    );
  }

  void markDone() {
    timer?.cancel();
    if (isBreak) {
      Navigator.pop(context);
      return;
    }
    final session = widget.focusService.recordSessionAndCompleteStep(
      id: 'ss_${DateTime.now().microsecondsSinceEpoch}',
      courseId: widget.action.courseId,
      assignmentId: widget.action.assignmentId,
      stepId: widget.action.step.id,
      minutesSpent: elapsedSeconds ~/ 60,
      secondsSpent: elapsedSeconds,
    );
    session.completedStep = true;
    widget.onChanged();
    openResult(elapsedSeconds, true);
  }

  Future<void> onEndEarly() async {
    if (isBreak) {
      timer?.cancel();
      Navigator.pop(context);
      return;
    }
    final wasRunning = isRunning;
    if (wasRunning) {
      timer?.cancel();
      setState(() => isRunning = false);
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End early?'),
        content: Text(
          'Save ${formatStudyTime(elapsedSeconds)} to history?',
        ),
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
    if (choice == null || choice == 'cancel') {
      if (wasRunning && secondsLeft > 0) toggleTimer();
      return;
    }
    timer?.cancel();
    if (choice == 'discard') {
      Navigator.pop(context);
      return;
    }
    final session = widget.focusService.recordStudySession(
      id: 'ss_${DateTime.now().microsecondsSinceEpoch}',
      courseId: widget.action.courseId,
      assignmentId: widget.action.assignmentId,
      stepId: widget.action.step.id,
      minutesSpent: elapsedSeconds ~/ 60,
      secondsSpent: elapsedSeconds,
    );
    session.endedEarly = true;
    widget.onChanged();
    openResult(elapsedSeconds, false);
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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) onEndEarly();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(isBreak ? 'Break' : 'Focus'),
          actions: [
            if (!isBreak)
              TextButton.icon(
                onPressed: openNotes,
                icon: const Icon(Icons.notes_rounded),
                label: const Text('Notes'),
              ),
          ],
        ),
        body: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isBreak)
                    const Text('Take a short break')
                  else ...[
                    Text(
                      widget.action.step.title,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${widget.action.courseName} · ${widget.action.assignmentTitle}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFF60605E)),
                    ),
                    if (widget.action.step.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        widget.action.step.description,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFF4E4E4E),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 32),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 28,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEEEF0),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      formatTime(secondsLeft),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.bold,
                      ),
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
                        child: Text(isRunning ? 'Pause' : 'Resume'),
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
                        child: Text(isBreak ? 'End break' : 'Complete step'),
                      ),
                      if (!isBreak) ...[
                        const SizedBox(width: 12),
                        TextButton(
                          onPressed: onEndEarly,
                          child: const Text('End session'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
