import '../model/course.dart';
import '../service/study_service.dart';

void addSampleData(StudyService study) {
  final today = DateTime.now();

  study.addCourse(Course(id: 'sample_mobile', name: 'Mobile Development'));
  study.addCourse(
    Course(id: 'sample_design', name: 'UI Design', color: CourseColor.orange),
  );
  study.addCourse(
    Course(id: 'sample_database', name: 'Database', color: CourseColor.green),
  );

  study.createAssignmentForCourse(
    courseId: 'sample_mobile',
    assignmentId: 'sample_app',
    title: 'Build the study app',
    dueDate: today.add(const Duration(days: 2)),
    hasDueTime: false,
  );
  final homeStep = study.addStepToAssignment(
    assignmentId: 'sample_app',
    stepId: 'sample_screen',
    title: 'Build the home screen',
    description: 'Create a simple screen that shows the next study step.',
    estimatedMinutes: 25,
  );
  homeStep.studyNotes = 'Keep the layout simple and easy to read.';
  study.addStepToAssignment(
    assignmentId: 'sample_app',
    stepId: 'sample_test',
    title: 'Test the app',
    description: 'Check that the main buttons and screens work.',
    estimatedMinutes: 20,
  );

  study.createAssignmentForCourse(
    courseId: 'sample_design',
    assignmentId: 'sample_wireframes',
    title: 'Prepare wireframes',
    dueDate: today.add(const Duration(days: 4)),
    hasDueTime: false,
  );
  study.addStepToAssignment(
    assignmentId: 'sample_wireframes',
    stepId: 'sample_flow',
    title: 'Sketch the user flow',
    description: 'Draw the main steps a student takes in the app.',
    estimatedMinutes: 20,
  );

  study.createAssignmentForCourse(
    courseId: 'sample_database',
    assignmentId: 'sample_database_work',
    title: 'Database practice',
    dueDate: today.add(const Duration(days: 7)),
    hasDueTime: false,
  );
  study.addStepToAssignment(
    assignmentId: 'sample_database_work',
    stepId: 'sample_queries',
    title: 'Practice SQL queries',
    estimatedMinutes: 30,
  );
}
