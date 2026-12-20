import 'package:flutter/material.dart';

import '../model/study_session.dart';
import '../service/focus_service.dart';
import '../service/study_service.dart';

class HistoryScreen extends StatefulWidget {
  final StudyService studyService;
  final FocusService focusService;

  const HistoryScreen({
    super.key,
    required this.studyService,
    required this.focusService,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String? selectedCourseId;

  String formatDate(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final min = date.minute.toString().padLeft(2, '0');
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} $hour:$min';
  }

  String sessionOutcome(StudySession session) {
    if (session.completedStep) return 'Step completed';
    if (session.reopened) return 'Reopened';
    if (session.endedEarly) return 'Ended early';
    return 'Saved';
  }

  @override
  Widget build(BuildContext context) {
    final allSessions = widget.focusService.sessions.reversed.toList();
    final sessions = selectedCourseId == null
        ? allSessions
        : allSessions.where((s) => s.courseId == selectedCourseId).toList();
    final courses = widget.studyService.courses;

    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const Text(
            'Time by course',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          for (final course in courses)
            Card(
              color: selectedCourseId == course.id ? Colors.blue.shade50 : null,
              child: ListTile(
                title: Text(course.name),
                trailing: Text(
                  '${widget.focusService.getTotalStudyMinutesForCourse(course.id)} min',
                ),
                onTap: () {
                  setState(() {
                    selectedCourseId =
                        selectedCourseId == course.id ? null : course.id;
                  });
                },
              ),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text(
                'Recent sessions',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              if (selectedCourseId != null)
                TextButton(
                  onPressed: () {
                    setState(() {
                      selectedCourseId = null;
                    });
                  },
                  child: const Text('Show all'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (sessions.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No study sessions yet.'),
            )
          else
            for (final session in sessions)
              Builder(
                builder: (context) {
                  final course = widget.studyService.findCourseById(
                    session.courseId,
                  );
                  final assignment = widget.studyService.findAssignmentById(
                    session.assignmentId,
                  );
                  return Card(
                    child: ListTile(
                      title: Text(
                        '${course?.name ?? 'Course'} - ${assignment?.title ?? 'Task'}',
                      ),
                      subtitle: Text(
                        '${formatDate(session.completedAt)} | ${sessionOutcome(session)}',
                      ),
                      trailing: Text('${session.minutesSpent} min'),
                    ),
                  );
                },
              ),
        ],
      ),
    );
  }
}
