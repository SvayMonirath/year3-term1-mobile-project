import 'package:flutter/material.dart';

import '../service/focus_service.dart';
import '../service/study_service.dart';

class HistoryScreen extends StatelessWidget {
  final StudyService studyService;
  final FocusService focusService;

  const HistoryScreen({
    super.key,
    required this.studyService,
    required this.focusService,
  });

  String formatDate(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final min = date.minute.toString().padLeft(2, '0');
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} $hour:$min';
  }

  @override
  Widget build(BuildContext context) {
    final sessions = focusService.sessions.reversed.toList();
    final courses = studyService.courses;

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
              child: ListTile(
                title: Text(course.name),
                trailing: Text(
                  '${focusService.getTotalStudyMinutesForCourse(course.id)} min',
                ),
              ),
            ),
          const SizedBox(height: 16),
          const Text(
            'Recent sessions',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
                  final course = studyService.findCourseById(session.courseId);
                  final assignment = studyService.findAssignmentById(
                    session.assignmentId,
                  );
                  return Card(
                    child: ListTile(
                      title: Text(
                        '${course?.name ?? 'Course'} - ${assignment?.title ?? 'Task'}',
                      ),
                      subtitle: Text(
                        '${formatDate(session.completedAt)}${session.endedEarly ? ' (ended early)' : ''}',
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
