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
    int? secondsSpent,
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
      secondsSpent: secondsSpent,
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
    int? secondsSpent,
    DateTime? completedAt,
  }) {
    final session = recordStudySession(
      id: id,
      courseId: courseId,
      assignmentId: assignmentId,
      stepId: stepId,
      minutesSpent: minutesSpent,
      secondsSpent: secondsSpent,
      completedAt: completedAt,
    );

    studyService.completeStep(assignmentId: assignmentId, stepId: stepId);

    return session;
  }

  // total study minutes for this course
  int getTotalStudyMinutesForCourse(String courseId) {
    return getTotalStudySecondsForCourse(courseId) ~/ 60;
  }

  int getTotalStudySecondsForCourse(String courseId) {
    var total = 0;
    for (final session in _sessions) {
      if (session.courseId == courseId) {
        total += session.secondsSpent;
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
          total += session.secondsSpent;
        }
      }
    }
    return total ~/ 60;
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

    final uniqueDays = <DateTime>{};
    for (final session in _sessions) {
      if (session.secondsSpent > 0) {
        final date = session.completedAt;
        uniqueDays.add(DateTime(date.year, date.month, date.day));
      }
    }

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

    final uniqueDays = <DateTime>{};
    for (final session in _sessions) {
      if (session.secondsSpent > 0) {
        final date = session.completedAt;
        uniqueDays.add(DateTime(date.year, date.month, date.day));
      }
    }
    var longest = 0;
    for (final day in uniqueDays) {
      final previousDay = DateTime(day.year, day.month, day.day - 1);
      if (uniqueDays.contains(previousDay)) continue;

      var current = 0;
      var checkDay = day;
      while (uniqueDays.contains(checkDay)) {
        current++;
        checkDay = DateTime(checkDay.year, checkDay.month, checkDay.day + 1);
      }
      if (current > longest) longest = current;
    }

    return longest;
  }

  // was this worked on today
  bool isTaskInProgress(String assignmentId, {DateTime? relativeNow}) {
    final now = relativeNow ?? DateTime.now();
    final cutoff = now.subtract(const Duration(hours: 24));
    return _sessions.any(
      (s) =>
          s.assignmentId == assignmentId &&
          s.secondsSpent > 0 &&
          s.completedAt.isAfter(cutoff),
    );
  }

  // recommended step base on how soon is a due date, how much progress has been made, has it been worked on recently, type of assignment, and how long it will take to complete
  double calculatePriorityScore(
    Assignment assignment, {
    DateTime? relativeNow,
    List<String>? reasons,
  }) {
    final now = relativeNow ?? DateTime.now();

    double urgencyScore;
    int? hoursRemaining;

    if (assignment.dueDate == null) {
      urgencyScore = 20.0;
      reasons?.add('No due date');
    } else {
      final diff = assignment.deadline!.difference(now);
      hoursRemaining = diff.inHours;

      if (hoursRemaining < -168) {
        // more than 7 days late: lower score so current work comes first
        urgencyScore = 40.0;
        reasons?.add('Overdue more than a week');
      } else if (diff <= Duration.zero) {
        urgencyScore = 100.0;
        reasons?.add('Overdue');
      } else if (hoursRemaining <= 24) {
        urgencyScore = 80.0;
        reasons?.add('Due soon');
      } else if (hoursRemaining <= 72) {
        urgencyScore = 50.0;
        reasons?.add('Due in the next few days');
      } else {
        urgencyScore = 20.0;
        reasons?.add('Due later');
      }
    }

    final momentumScore = assignment.progress * 30.0;
    if (momentumScore > 0) {
      final completed = assignment.steps
          .where((step) => step.isCompleted)
          .length;
      reasons?.add('$completed of ${assignment.steps.length} steps complete');
    }
    final resumeBonus = isTaskInProgress(assignment.id, relativeNow: now)
        ? 15.0
        : 0.0;
    if (resumeBonus > 0) reasons?.add('Studied in the last 24 hours');

    double typeBonus;
    switch (assignment.type) {
      case AssignmentType.exam:
        typeBonus = 15.0;
        reasons?.add('Exam');
        break;
      case AssignmentType.project:
        typeBonus = 10.0;
        reasons?.add('Project');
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
        reasons?.add('More than 2 hours left');
      } else if (assignment.remainingMinutes >= 60) {
        heavyTaskBonus = 5.0; // between 1 and 2 hours
        reasons?.add('At least 1 hour left');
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
        final pendingSteps = assignment.pendingSteps;
        if (pendingSteps.isEmpty && assignment.steps.isNotEmpty) continue;

        final reasons = <String>[];
        final score = calculatePriorityScore(
          assignment,
          relativeNow: relativeNow,
          reasons: reasons,
        );

        allActions.add(
          RecommendedAction(
            step: pendingSteps.isEmpty ? null : pendingSteps.first,
            assignmentId: assignment.id,
            assignmentTitle: assignment.title,
            dueDate: assignment.dueDate,
            courseId: course.id,
            courseName: course.name,
            courseColor: course.color,
            priorityScore: score,
            reasons: List.unmodifiable(reasons),
          ),
        );
      }
    }

    final topActions = <RecommendedAction>[];
    while (allActions.isNotEmpty && topActions.length < limit) {
      var bestIndex = 0;
      for (var i = 1; i < allActions.length; i++) {
        if (allActions[i].priorityScore > allActions[bestIndex].priorityScore) {
          bestIndex = i;
        }
      }
      topActions.add(allActions.removeAt(bestIndex));
    }
    return topActions;
  }

  TodayWins getTodayWins({DateTime? relativeNow}) {
    final now = relativeNow ?? DateTime.now();
    int minutes = 0;
    int stepsDone = 0;
    int sessionsCount = 0;
    final completedSteps = <StudySession>[];
    for (final session in _sessions) {
      final date = session.completedAt;
      if (date.year == now.year &&
          date.month == now.month &&
          date.day == now.day) {
        sessionsCount++;
        minutes += session.secondsSpent;
        if (session.completedStep && !session.reopened) {
          var alreadyAdded = false;
          for (final completed in completedSteps) {
            if (completed.assignmentId == session.assignmentId &&
                completed.stepId == session.stepId) {
              alreadyAdded = true;
              break;
            }
          }
          if (!alreadyAdded) completedSteps.add(session);
        }
      }
    }
    for (final completed in completedSteps) {
      for (var i = _sessions.length - 1; i >= 0; i--) {
        final session = _sessions[i];
        if (session.assignmentId == completed.assignmentId &&
            session.stepId == completed.stepId &&
            (session.completedStep || session.reopened)) {
          if (session.completedStep) stepsDone++;
          break;
        }
      }
    }
    return TodayWins(
      minutes: minutes ~/ 60,
      stepsDone: stepsDone,
      sessionsCount: sessionsCount,
    );
  }

  void syncStepSessions({
    required String stepId,
    required bool isDone,
    String? assignmentId,
  }) {
    for (var i = _sessions.length - 1; i >= 0; i--) {
      final s = _sessions[i];
      if (s.stepId != stepId) continue;
      if (assignmentId != null && s.assignmentId != assignmentId) continue;
      if (!isDone && s.completedStep) {
        s.completedStep = false;
        s.reopened = true;
        break;
      } else if (isDone && s.reopened) {
        s.completedStep = true;
        s.reopened = false;
        break;
      }
    }
  }

  RecommendedAction? getNextSessionStep({
    required String courseId,
    required String assignmentId,
    DateTime? relativeNow,
  }) {
    final course = studyService.findCourseById(courseId);
    final assignment = course?.findAssignmentById(assignmentId);
    if (course == null ||
        assignment == null ||
        assignment.isCompleted ||
        assignment.pendingSteps.isEmpty) {
      return null;
    }
    return RecommendedAction(
      step: assignment.pendingSteps.first,
      assignmentId: assignment.id,
      assignmentTitle: assignment.title,
      dueDate: assignment.dueDate,
      courseId: course.id,
      courseName: course.name,
      courseColor: course.color,
      priorityScore: calculatePriorityScore(
        assignment,
        relativeNow: relativeNow,
      ),
    );
  }

  RankedAssignments rankAssignments(
    Course course, {
    AssignmentFilter filter = AssignmentFilter.all,
    DateTime? relativeNow,
  }) {
    final now = relativeNow ?? DateTime.now();
    int effortScore(int pendingMins, int pendingCount) {
      if (pendingMins <= 20 && pendingCount <= 2) return 1;
      if (pendingMins > 50 || pendingCount >= 4) return 3;
      return 2;
    }

    final entries = <_RankedEntry>[];
    for (final assignment in course.assignments) {
      var pendingMins = 0;
      var pendingCount = 0;
      for (final step in assignment.steps) {
        if (!step.isCompleted) {
          pendingMins += step.estimatedMinutes;
          pendingCount++;
        }
      }
      final isDone =
          assignment.isCompleted ||
          (assignment.steps.isNotEmpty && pendingCount == 0);
      final priorityScore = !assignment.isCompleted && pendingCount > 0
          ? calculatePriorityScore(assignment, relativeNow: now)
          : (assignment.steps.isEmpty ? 10.0 : -100.0);
      entries.add(
        _RankedEntry(
          assignment: assignment,
          isDone: isDone,
          pendingMins: pendingMins,
          effortScore: effortScore(pendingMins, pendingCount),
          priorityScore: priorityScore,
        ),
      );
    }

    _RankedEntry? topEntry;
    for (final entry in entries) {
      if (!entry.isDone &&
          (topEntry == null || entry.priorityScore > topEntry.priorityScore)) {
        topEntry = entry;
      }
    }

    bool comesBefore(_RankedEntry first, _RankedEntry second) {
      if (filter == AssignmentFilter.all) return false;
      if (first.isDone != second.isDone) return !first.isDone;
      switch (filter) {
        case AssignmentFilter.all:
          return false;
        case AssignmentFilter.priority:
          return first.priorityScore > second.priorityScore;
        case AssignmentFilter.easiest:
          if (first.effortScore != second.effortScore) {
            return first.effortScore < second.effortScore;
          }
          return first.pendingMins < second.pendingMins;
        case AssignmentFilter.hardest:
          if (first.effortScore != second.effortScore) {
            return first.effortScore > second.effortScore;
          }
          return first.pendingMins > second.pendingMins;
        case AssignmentFilter.dueSoon:
          return first.assignment.deadline!.isBefore(
            second.assignment.deadline!,
          );
      }
    }

    final sorted = <_RankedEntry>[];
    for (final entry in entries) {
      if (filter == AssignmentFilter.dueSoon &&
          entry.assignment.dueDate == null) {
        continue;
      }
      var index = 0;
      while (index < sorted.length && !comesBefore(entry, sorted[index])) {
        index++;
      }
      sorted.insert(index, entry);
    }
    final assignments = <Assignment>[];
    for (final entry in sorted) {
      assignments.add(entry.assignment);
    }
    return RankedAssignments(
      topPriority: topEntry?.assignment,
      items: assignments,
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
