import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile_project/main.dart';
import 'package:mobile_project/model/assignment.dart';
import 'package:mobile_project/model/assignment_step.dart';
import 'package:mobile_project/model/course.dart';
import 'package:mobile_project/screens/profile_screen.dart';
import 'package:mobile_project/screens/steps_screen.dart';
import 'package:mobile_project/screens/timer_screen.dart';
import 'package:mobile_project/service/focus_service.dart';
import 'package:mobile_project/service/recommended_action.dart';
import 'package:mobile_project/service/study_service.dart';

void main() {
  testWidgets('app switches tabs and timer counts down', (tester) async {
    final studyService = StudyService();
    final focusService = FocusService(studyService: studyService);

    studyService.addCourse(Course(id: 'c1', name: 'Mobile Dev'));
    studyService.createAssignmentForCourse(
      courseId: 'c1',
      assignmentId: 'a1',
      title: 'UI MVP',
      type: AssignmentType.project,
      steps: [
        AssignmentStep(
          id: 's1',
          title: 'Build home screen',
          estimatedMinutes: 1,
        ),
      ],
    );

    await tester.pumpWidget(
      MyApp(studyService: studyService, focusService: focusService),
    );

    expect(find.text('Today'), findsWidgets);
    expect(find.text('Build home screen'), findsOneWidget);

    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    expect(find.text('Mobile Dev'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('No study sessions yet.'), findsOneWidget);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('01:00'), findsOneWidget);

    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('00:58'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Step completed'), findsOneWidget);
    expect(find.text('1 min logged'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(
      find.text('Nothing left to do. Add a course or step.'),
      findsOneWidget,
    );

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('1 min'), findsWidgets);
  });

  testWidgets('edit course and delete confirmation work', (tester) async {
    final studyService = StudyService();
    final focusService = FocusService(studyService: studyService);
    studyService.addCourse(Course(id: 'c1', name: 'Math'));

    await tester.pumpWidget(
      MyApp(studyService: studyService, focusService: focusService),
    );

    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Algebra');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Algebra'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Algebra'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('No courses yet. Tap + to add one.'), findsOneWidget);
  });

  testWidgets('steps screen reorders and confirms delete', (tester) async {
    final studyService = StudyService();
    final focusService = FocusService(studyService: studyService);
    final course = Course(id: 'c1', name: 'CS');
    studyService.addCourse(course);
    final assignment = studyService.createAssignmentForCourse(
      courseId: 'c1',
      assignmentId: 'a1',
      title: 'Lab 1',
      steps: [
        AssignmentStep(id: 's1', title: 'First', estimatedMinutes: 10),
        AssignmentStep(id: 's2', title: 'Second', estimatedMinutes: 15),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: StepsScreen(
          course: course,
          assignment: assignment,
          studyService: studyService,
          focusService: focusService,
          onChanged: () {},
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.arrow_downward));
    await tester.pumpAndSettle();
    expect(assignment.steps.first.title, 'Second');

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(assignment.steps.length, 1);
    expect(find.text('First'), findsOneWidget);
  });

  testWidgets('profile screen checks limit is not below goal', (tester) async {
    final studyService = StudyService();

    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(studyService: studyService, onChanged: () {}),
      ),
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '180');
    await tester.enterText(fields.at(1), '60');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('must be at least 180'), findsOneWidget);
    expect(studyService.profile.dailyStudyGoalMinutes, 120);

    await tester.enterText(fields.at(1), '240');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(studyService.profile.dailyStudyGoalMinutes, 180);
    expect(studyService.profile.dailyWorkloadLimitMinutes, 240);
  });

  testWidgets('timer pauses during stop dialog and resumes on keep going', (
    tester,
  ) async {
    final studyService = StudyService();
    final focusService = FocusService(studyService: studyService);
    final course = Course(id: 'c1', name: 'CS');
    final step = AssignmentStep(id: 's1', title: 'Read', estimatedMinutes: 1);
    studyService.addCourse(course);
    studyService.createAssignmentForCourse(
      courseId: 'c1',
      assignmentId: 'a1',
      title: 'HW',
      steps: [step],
    );
    final action = RecommendedAction(
      step: step,
      assignmentId: 'a1',
      assignmentTitle: 'HW',
      courseId: 'c1',
      courseName: 'CS',
      courseColor: CourseColor.blue,
      priorityScore: 10,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: TimerScreen(
          focusService: focusService,
          action: action,
          onChanged: () {},
        ),
      ),
    );

    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('00:58'), findsOneWidget);

    await tester.tap(find.text('Save and stop'));
    await tester.pumpAndSettle();
    expect(find.text('Stop timer?'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('00:58'), findsOneWidget);

    await tester.tap(find.text('Keep going'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('00:56'), findsOneWidget);
  });
}
