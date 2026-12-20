import 'package:flutter/material.dart';

import 'model/assignment.dart';
import 'model/assignment_step.dart';
import 'model/course.dart';
import 'screens/home_screen.dart';
import 'service/focus_service.dart';
import 'service/study_service.dart';

void main() {
  final studyService = StudyService();
  final focusService = FocusService(studyService: studyService);

  final mobile = Course(id: 'c1', name: 'Mobile Dev', color: CourseColor.blue);
  final database = Course(
    id: 'c2',
    name: 'Database',
    color: CourseColor.green,
  );
  studyService.addCourse(mobile);
  studyService.addCourse(database);

  final now = DateTime.now();
  studyService.createAssignmentForCourse(
    courseId: 'c1',
    assignmentId: 'a1',
    title: 'Flutter UI MVP',
    dueDate: now.add(const Duration(days: 1)),
    type: AssignmentType.project,
    steps: [
      AssignmentStep(id: 's1', title: 'Build home screen', estimatedMinutes: 25),
      AssignmentStep(id: 's2', title: 'Build courses screen', estimatedMinutes: 20),
    ],
  );
  studyService.createAssignmentForCourse(
    courseId: 'c2',
    assignmentId: 'a2',
    title: 'SQL Homework',
    dueDate: now.add(const Duration(days: 3)),
    type: AssignmentType.homework,
    steps: [
      AssignmentStep(id: 's3', title: 'Read chapter 4', estimatedMinutes: 15),
    ],
  );

  runApp(MyApp(studyService: studyService, focusService: focusService));
}

class MyApp extends StatelessWidget {
  final StudyService studyService;
  final FocusService focusService;

  const MyApp({
    super.key,
    required this.studyService,
    required this.focusService,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Study Focus',
      debugShowCheckedModeBanner: false,
      home: HomeScreen(
        studyService: studyService,
        focusService: focusService,
      ),
    );
  }
}
