import 'package:flutter/material.dart';

import '../../model/study_session.dart';
import '../../service/focus_service.dart';
import '../../service/study_service.dart';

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
    final hour = date.hour < 10 ? '0${date.hour}' : '${date.hour}';
    final min = date.minute < 10 ? '0${date.minute}' : '${date.minute}';
    return '${date.day}/${date.month}/${date.year} $hour:$min';
  }

  String sessionOutcome(StudySession session) {
    if (session.completedStep || session.reopened) return 'Step completed';
    if (session.endedEarly) return 'Ended early';
    return 'Saved';
  }

  Widget buildSessionCard(StudySession session) {
    final course = widget.studyService.findCourseById(session.courseId);
    final assignment = widget.studyService.findAssignmentById(
      session.assignmentId,
    );
    final matches = assignment?.steps.where(
      (step) => step.id == session.stepId,
    );
    final step = matches != null && matches.isNotEmpty ? matches.first : null;
    final largeText = MediaQuery.textScalerOf(context).scale(1) >= 1.3;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE4E4E0))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step?.title ?? assignment?.title ?? 'Task',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF242424),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (step != null && assignment != null) assignment.title,
                    if (course != null) course.name,
                  ].join(' · '),
                  style: const TextStyle(color: Color(0xFF60605E)),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatDate(session.completedAt)} · ${sessionOutcome(session)}${largeText ? ' · ${formatStudyTime(session.secondsSpent)}' : ''}',
                  style: const TextStyle(
                    color: Color(0xFF60605E),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (!largeText) ...[
            const SizedBox(width: 12),
            Text(
              formatStudyTime(session.secondsSpent),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF242424),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allSessions = <StudySession>[];
    for (final session in widget.focusService.sessions) {
      var index = 0;
      while (index < allSessions.length &&
          !session.completedAt.isAfter(allSessions[index].completedAt)) {
        index++;
      }
      allSessions.insert(index, session);
    }
    final courses = widget.studyService.courses;
    if (selectedCourseId != null &&
        !courses.any((course) => course.id == selectedCourseId)) {
      selectedCourseId = null;
    }
    final sessions = selectedCourseId == null
        ? allSessions
        : allSessions.where((s) => s.courseId == selectedCourseId).toList();

    final totalSeconds = allSessions.fold<int>(
      0,
      (total, session) => total + session.secondsSpent,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F8F6),
        foregroundColor: const Color(0xFF242424),
        title: const Text(
          'History',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w600),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        itemCount: sessions.length + 1,
        itemBuilder: (context, index) {
          if (index > 0) return buildSessionCard(sessions[index - 1]);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8EED6),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total study time · all courses',
                      style: TextStyle(
                        color: Color(0xFF4C4858),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatStudyTime(totalSeconds),
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF242424),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${allSessions.length} ${allSessions.length == 1 ? 'session' : 'sessions'} logged',
                      style: const TextStyle(color: Color(0xFF60605E)),
                    ),
                  ],
                ),
              ),
              if (courses.isNotEmpty) ...[
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ExpansionTile(
                    key: const PageStorageKey('history_course_breakdown'),
                    shape: const Border(),
                    collapsedShape: const Border(),
                    title: const Text(
                      'Time by course',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      selectedCourseId == null
                          ? 'View breakdown and filter sessions'
                          : 'Filtering by ${courses.firstWhere((course) => course.id == selectedCourseId).name}',
                      style: const TextStyle(color: Color(0xFF60605E)),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    children: [
                      for (final course in courses)
                        Semantics(
                          selected: selectedCourseId == course.id,
                          button: true,
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: Text(course.name),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  formatStudyTime(
                                    widget.focusService
                                        .getTotalStudySecondsForCourse(
                                          course.id,
                                        ),
                                  ),
                                ),
                                if (selectedCourseId == course.id) ...[
                                  const SizedBox(width: 8),
                                  const Icon(Icons.check, size: 20),
                                ],
                              ],
                            ),
                            onTap: () => setState(
                              () => selectedCourseId =
                                  selectedCourseId == course.id
                                  ? null
                                  : course.id,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Recent sessions',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF242424),
                      ),
                    ),
                  ),
                  if (selectedCourseId != null)
                    TextButton(
                      onPressed: () => setState(() => selectedCourseId = null),
                      child: const Text('Show all'),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (sessions.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    selectedCourseId == null
                        ? 'No study sessions yet. Start a focus session and your time will appear here.'
                        : 'No sessions for this course.',
                    style: const TextStyle(color: Color(0xFF60605E)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
