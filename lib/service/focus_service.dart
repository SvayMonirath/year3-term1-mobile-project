import '../model/assignment.dart';
import '../model/course.dart';
import '../model/study_session.dart';
import 'recommended_action.dart';
import 'study_service.dart';

class FocusService {
  final StudyService studyService;
  final List<StudySession> _sessions = [];

  FocusService({required this.studyService});

  List<StudySession> get sessions => List.unmodifiable(_sessions);

  void removeSessionsForCourse(String courseId) {
    _sessions.removeWhere((s) => s.courseId == courseId);
  }

  void removeSessionsForAssignment(String assignmentId) {
    _sessions.removeWhere((s) => s.assignmentId == assignmentId);
  }

  StudySession recordStudySession({
    required String id,
    required String courseId,
    required String assignmentId,
    required String stepId,
    required int minutesSpent,
    DateTime? completedAt,
  }) {
    final course = studyService.findCourseById(courseId);
    if (course == null) {
      throw ArgumentError('course not found');
    }

    final assignment = course.findAssignmentById(assignmentId);
    if (assignment == null) {
      throw ArgumentError('assignment not found');
    }

    final stepExists = assignment.steps.any((s) => s.id == stepId);
    if (!stepExists) {
      throw ArgumentError('step not found');
    }

    final session = StudySession(
      id: id,
      courseId: courseId,
      assignmentId: assignmentId,
      stepId: stepId,
      minutesSpent: minutesSpent,
      completedAt: completedAt,
    );

    _sessions.add(session);
    return session;
  }

  StudySession recordSessionAndCompleteStep({
    required String id,
    required String courseId,
    required String assignmentId,
    required String stepId,
    required int minutesSpent,
    DateTime? completedAt,
  }) {
    final session = recordStudySession(
      id: id,
      courseId: courseId,
      assignmentId: assignmentId,
      stepId: stepId,
      minutesSpent: minutesSpent,
      completedAt: completedAt,
    );

    studyService.completeStep(assignmentId: assignmentId, stepId: stepId);

    return session;
  }

  // total study minutes for this course
  int getTotalStudyMinutesForCourse(String courseId) {
    var total = 0;
    for (final session in _sessions) {
      if (session.courseId == courseId) {
        total += session.minutesSpent;
      }
    }
    return total;
  }

  // total study minutes on this day
  int getDailyStudyMinutes(DateTime date, {String? courseId}) {
    final target = DateTime(date.year, date.month, date.day);
    var total = 0;
    for (final session in _sessions) {
      final sessionDay = DateTime(
        session.completedAt.year,
        session.completedAt.month,
        session.completedAt.day,
      );
      if (sessionDay == target) {
        if (courseId == null || session.courseId == courseId) {
          total += session.minutesSpent;
        }
      }
    }
    return total;
  }

  // progress towards daily goal (e.g. 0.5 = 50%)
  double getDailyGoalProgress(DateTime date) {
    final goal = studyService.profile.dailyStudyGoalMinutes;
    if (goal == 0) return 1.0;
    return getDailyStudyMinutes(date) / goal;
  }

  // check if daily goal is reached
  bool isDailyGoalMet(DateTime date) {
    return getDailyStudyMinutes(date) >=
        studyService.profile.dailyStudyGoalMinutes;
  }

  // count days in a row studied
  int getCurrentStudyStreakDays({DateTime? relativeNow}) {
    if (_sessions.isEmpty) return 0;

    final uniqueDays = _sessions.map((s) {
      return DateTime(
        s.completedAt.year,
        s.completedAt.month,
        s.completedAt.day,
      );
    }).toSet();

    final now = relativeNow ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    var streak = 0;
    DateTime checkDate;

    if (uniqueDays.contains(today)) {
      streak = 1;
      checkDate = DateTime(today.year, today.month, today.day - 1);
    } else {
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      if (!uniqueDays.contains(yesterday)) {
        return 0;
      }
      streak = 1;
      checkDate = DateTime(yesterday.year, yesterday.month, yesterday.day - 1);
    }

    while (uniqueDays.contains(checkDate)) {
      streak++;
      checkDate = DateTime(checkDate.year, checkDate.month, checkDate.day - 1);
    }

    return streak;
  }

  // longest streak ever
  int getLongestStudyStreakDays() {
    if (_sessions.isEmpty) return 0;

    final sortedDays =
        _sessions
            .map((s) {
              return DateTime(
                s.completedAt.year,
                s.completedAt.month,
                s.completedAt.day,
              );
            })
            .toSet()
            .toList()
          ..sort();

    var longest = 1;
    var current = 1;

    for (var i = 0; i < sortedDays.length - 1; i++) {
      final nextDay = DateTime(
        sortedDays[i].year,
        sortedDays[i].month,
        sortedDays[i].day + 1,
      );
      if (sortedDays[i + 1] == nextDay) {
        current++;
        if (current > longest) longest = current;
      } else {
        current = 1;
      }
    }

    return longest;
  }

  // was this worked on today
  bool isTaskInProgress(String assignmentId, {DateTime? relativeNow}) {
    final now = relativeNow ?? DateTime.now();
    final cutoff = now.subtract(const Duration(hours: 24));
    return _sessions.any(
      (s) => s.assignmentId == assignmentId && s.completedAt.isAfter(cutoff),
    );
  }

  // recommended step base on how soon is a due date, how much progress has been made, has it been worked on recently, type of assignment, and how long it will take to complete
  double calculatePriorityScore(
    Assignment assignment, {
    DateTime? relativeNow,
  }) {
    final now = relativeNow ?? DateTime.now();

    double urgencyScore;
    int? hoursRemaining;

    if (assignment.dueDate == null) {
      urgencyScore = 20.0;
    } else {
      final diff = assignment.dueDate!.difference(now);
      hoursRemaining = diff.inHours;

      if (hoursRemaining < -168) {
        // more than 7 days late: lower score so current work comes first
        urgencyScore = 40.0;
      } else if (hoursRemaining <= 0) {
        urgencyScore = 100.0;
      } else if (hoursRemaining <= 24) {
        urgencyScore = 80.0;
      } else if (hoursRemaining <= 72) {
        urgencyScore = 50.0;
      } else {
        urgencyScore = 20.0;
      }
    }

    final momentumScore = assignment.progress * 30.0;
    final resumeBonus = isTaskInProgress(assignment.id, relativeNow: now)
        ? 15.0
        : 0.0;

    double typeBonus;
    switch (assignment.type) {
      case AssignmentType.exam:
        typeBonus = 15.0;
        break;
      case AssignmentType.project:
        typeBonus = 10.0;
        break;
      case AssignmentType.homework:
        typeBonus = 0.0;
        break;
    }

    // extra points for medium and heavy tasks due in next 2 days
    double heavyTaskBonus = 0.0;
    if (hoursRemaining != null && hoursRemaining <= 48 && hoursRemaining > 0) {
      if (assignment.remainingMinutes > 120) {
        heavyTaskBonus = 10.0; // over 2 hours
      } else if (assignment.remainingMinutes >= 60) {
        heavyTaskBonus = 5.0; // between 1 and 2 hours
      }
    }

    return urgencyScore +
        momentumScore +
        resumeBonus +
        typeBonus +
        heavyTaskBonus;
  }

  List<RecommendedAction> getTopRecommendedSteps({
    int limit = 3,
    DateTime? relativeNow,
  }) {
    if (limit <= 0) return [];

    final List<RecommendedAction> allActions = [];

    for (final course in studyService.courses) {
      for (final assignment in course.activeAssignments) {
        if (assignment.pendingSteps.isEmpty) continue;

        final score = calculatePriorityScore(
          assignment,
          relativeNow: relativeNow,
        );

        allActions.add(
          RecommendedAction(
            step: assignment.pendingSteps.first,
            assignmentId: assignment.id,
            assignmentTitle: assignment.title,
            dueDate: assignment.dueDate,
            courseId: course.id,
            courseName: course.name,
            courseColor: course.color,
            priorityScore: score,
          ),
        );
      }
    }

    // highest score first
    allActions.sort((a, b) => b.priorityScore.compareTo(a.priorityScore));

    return allActions.take(limit).toList();
  }

  /// Summarizes today's logged focus minutes, completed steps, and session count.
  TodayWins getTodayWins({DateTime? relativeNow}) {
    final now = relativeNow ?? DateTime.now();
    int minutes = 0;
    int stepsDone = 0;
    int sessionsCount = 0;
    for (final s in _sessions) {
      final d = s.completedAt;
      if (d.year == now.year && d.month == now.month && d.day == now.day) {
        sessionsCount++;
        minutes += s.minutesSpent;
        if (s.completedStep && !s.reopened) {
          stepsDone++;
        }
      }
    }
    return TodayWins(
      minutes: minutes,
      stepsDone: stepsDone,
      sessionsCount: sessionsCount,
    );
  }

  /// Syncs logged sessions when a step is unticked (reopened) or re-ticked.
  void syncStepSessions({required String stepId, required bool isDone}) {
    for (final s in _sessions) {
      if (s.stepId != stepId) continue;
      if (!isDone && s.completedStep) {
        s.completedStep = false;
        s.reopened = true;
      } else if (isDone && s.reopened) {
        s.completedStep = true;
        s.reopened = false;
      }
    }
  }

  /// Returns the next unfinished step in the same assignment, or top global pick.
  RecommendedAction? getNextSessionStep({
    required String courseId,
    required String assignmentId,
    DateTime? relativeNow,
  }) {
    final all = getTopRecommendedSteps(limit: 100, relativeNow: relativeNow);
    for (final action in all) {
      if (action.courseId == courseId && action.assignmentId == assignmentId) {
        return action;
      }
    }
    return all.isNotEmpty ? all.first : null;
  }

  /// Ranks and filters assignments within a single course.
  RankedAssignments rankAssignments(
    Course course, {
    AssignmentFilter filter = AssignmentFilter.all,
    DateTime? relativeNow,
  }) {
    final now = relativeNow ?? DateTime.now();
    final recMap = <String, RecommendedAction>{
      for (final r in getTopRecommendedSteps(limit: 100, relativeNow: now))
        if (r.courseId == course.id) r.assignmentId: r,
    };

    int effortScore(int pendingMins, int pendingCount) {
      if (pendingMins <= 20 && pendingCount <= 2) return 1;
      if (pendingMins > 50 || pendingCount >= 4) return 3;
      return 2;
    }

    final entries = course.assignments.map((a) {
      final pending = a.steps.where((s) => !s.isCompleted).toList();
      final pendingMins = pending.fold<int>(0, (sum, s) => sum + s.estimatedMinutes);
      final isDone = a.isCompleted || (a.steps.isNotEmpty && pending.isEmpty);
      final rec = recMap[a.id];
      return _RankedEntry(
        assignment: a,
        isDone: isDone,
        pendingMins: pendingMins,
        effortScore: effortScore(pendingMins, pending.length),
        priorityScore: rec?.priorityScore ?? (a.steps.isEmpty ? 10.0 : -100.0),
      );
    }).toList();

    final incomplete = entries.where((e) => !e.isDone).toList()
      ..sort((a, b) => b.priorityScore.compareTo(a.priorityScore));
    final topPriority = incomplete.isNotEmpty ? incomplete.first.assignment : null;

    List<_RankedEntry> sorted = List.of(entries);
    switch (filter) {
      case AssignmentFilter.all:
        break;
      case AssignmentFilter.priority:
        sorted.sort((a, b) {
          final doneCmp = (a.isDone ? 1 : 0).compareTo(b.isDone ? 1 : 0);
          return doneCmp != 0 ? doneCmp : b.priorityScore.compareTo(a.priorityScore);
        });
      case AssignmentFilter.easiest:
        sorted.sort((a, b) {
          final doneCmp = (a.isDone ? 1 : 0).compareTo(b.isDone ? 1 : 0);
          if (doneCmp != 0) return doneCmp;
          final effCmp = a.effortScore.compareTo(b.effortScore);
          return effCmp != 0 ? effCmp : a.pendingMins.compareTo(b.pendingMins);
        });
      case AssignmentFilter.hardest:
        sorted.sort((a, b) {
          final doneCmp = (a.isDone ? 1 : 0).compareTo(b.isDone ? 1 : 0);
          if (doneCmp != 0) return doneCmp;
          final effCmp = b.effortScore.compareTo(a.effortScore);
          return effCmp != 0 ? effCmp : b.pendingMins.compareTo(a.pendingMins);
        });
      case AssignmentFilter.dueSoon:
        sorted = sorted.where((e) => e.assignment.dueDate != null).toList()
          ..sort((a, b) {
            final doneCmp = (a.isDone ? 1 : 0).compareTo(b.isDone ? 1 : 0);
            if (doneCmp != 0) return doneCmp;
            return a.assignment.dueDate!.compareTo(b.assignment.dueDate!);
          });
    }

    return RankedAssignments(
      topPriority: topPriority,
      items: sorted.map((e) => e.assignment).toList(),
    );
  }
}

class TodayWins {
  final int minutes;
  final int stepsDone;
  final int sessionsCount;

  const TodayWins({
    required this.minutes,
    required this.stepsDone,
    required this.sessionsCount,
  });
}

enum AssignmentFilter { all, priority, easiest, hardest, dueSoon }

class RankedAssignments {
  final Assignment? topPriority;
  final List<Assignment> items;

  const RankedAssignments({required this.topPriority, required this.items});
}

class _RankedEntry {
  final Assignment assignment;
  final bool isDone;
  final int pendingMins;
  final int effortScore;
  final double priorityScore;

  const _RankedEntry({
    required this.assignment,
    required this.isDone,
    required this.pendingMins,
    required this.effortScore,
    required this.priorityScore,
  });
}
