import '../../model/assignment.dart';
import '../../model/course.dart';

bool assignmentIsDone(Assignment assignment) =>
    assignment.isCompleted ||
    (assignment.steps.isNotEmpty && assignment.pendingSteps.isEmpty);

class CourseProgress {
  CourseProgress(Course course) {
    for (final assignment in course.assignments) {
      if (assignmentIsDone(assignment)) {
        completed.add(assignment);
      } else {
        active.add(assignment);
      }
    }
  }

  final List<Assignment> active = [];
  final List<Assignment> completed = [];

  int get stepsLeft {
    var total = 0;
    for (final assignment in active) {
      total += assignment.pendingSteps.length;
    }
    return total;
  }
}
