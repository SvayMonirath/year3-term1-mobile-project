String formatStudyTime(int seconds) {
  final minutes = seconds ~/ 60;
  final remainingSeconds = seconds % 60;
  if (remainingSeconds == 0) return '$minutes min';
  if (minutes == 0) return '$remainingSeconds sec';
  return '$minutes min $remainingSeconds sec';
}

class StudySession {
  final String _id;
  final String _courseId;
  final String _assignmentId;
  final String _stepId;
  final int secondsSpent;
  final DateTime _completedAt;
  bool completedStep;
  bool endedEarly;
  bool reopened;

  StudySession({
    required String id,
    required String courseId,
    required String assignmentId,
    required String stepId,
    required int minutesSpent,
    int? secondsSpent,
    DateTime? completedAt,
    this.completedStep = false,
    this.endedEarly = false,
    this.reopened = false,
  }) : secondsSpent = secondsSpent ?? minutesSpent * 60,
       _id = id.trim(),
       _courseId = courseId.trim(),
       _assignmentId = assignmentId.trim(),
       _stepId = stepId.trim(),
       _completedAt = completedAt ?? DateTime.now() {
    if (_id.isEmpty) {
      throw ArgumentError('session id cannot be empty');
    }
    if (_courseId.isEmpty) {
      throw ArgumentError('course id cannot be empty');
    }
    if (_assignmentId.isEmpty) {
      throw ArgumentError('assignment id cannot be empty');
    }
    if (_stepId.isEmpty) {
      throw ArgumentError('step id cannot be empty');
    }
    if (minutesSpent < 0 || this.secondsSpent < 0) {
      throw ArgumentError('time spent cannot be negative');
    }
  }

  String get id => _id;
  String get courseId => _courseId;
  String get assignmentId => _assignmentId;
  String get stepId => _stepId;
  int get minutesSpent => secondsSpent ~/ 60;
  DateTime get completedAt => _completedAt;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StudySession && other._id == _id;
  }

  @override
  int get hashCode => _id.hashCode;

  @override
  String toString() {
    return 'StudySession(id: $_id, course: $_courseId, seconds: $secondsSpent, at: $_completedAt)';
  }
}
