import '../model/course.dart';
import '../model/assignment_step.dart';

class RecommendedAction {
  final AssignmentStep? _step;
  AssignmentStep get step => _step!;
  bool get needsStep => _step == null;
  final String assignmentId;
  final String assignmentTitle;
  final DateTime? dueDate;
  final String courseId;
  final String courseName;
  final CourseColor courseColor;
  final double priorityScore;
  final List<String> reasons;

  const RecommendedAction({
    required this._step,
    required this.assignmentId,
    required this.assignmentTitle,
    this.dueDate,
    required this.courseId,
    required this.courseName,
    required this.courseColor,
    required this.priorityScore,
    this.reasons = const [],
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RecommendedAction &&
        other._step == _step &&
        other.assignmentId == assignmentId &&
        other.courseId == courseId;
  }

  @override
  int get hashCode => Object.hash(_step, assignmentId, courseId);

  @override
  String toString() {
    return 'RecommendedAction(step: ${_step?.title}, assignment: $assignmentTitle, course: $courseName, score: $priorityScore)';
  }
}
