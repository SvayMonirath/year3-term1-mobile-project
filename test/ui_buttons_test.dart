import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/model/assignment_step.dart';
import 'package:mobile_project/model/course.dart';
import 'package:mobile_project/service/focus_service.dart';
import 'package:mobile_project/service/study_service.dart';
import 'package:mobile_project/ui/screens/assignments/assignment_form.dart';
import 'package:mobile_project/ui/screens/courses/course_form.dart';
import 'package:mobile_project/ui/screens/profile_screen.dart';
import 'package:mobile_project/ui/screens/assignment_steps/assignment_step_form.dart';
import 'package:mobile_project/ui/screens/assignment_steps/assignment_steps_screen.dart';

void main() {
  testWidgets('forms show save and cancel and keep validation', (tester) async {
    final service = StudyService();
    final screens = <Widget>[
      const CourseForm(),
      const AssignmentForm(courseId: 'c'),
      const AssignmentStepForm(),
      ProfileScreen(studyService: service, onChanged: () {}),
    ];
    for (final screen in screens) {
      await tester.pumpWidget(MaterialApp(home: screen));
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      if (screen is! ProfileScreen) {
        await tester.tap(find.text('Save'));
        await tester.pump();
        expect(find.textContaining('need '), findsWidgets);
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('step buttons edit and confirm deletion', (tester) async {
    final service = StudyService();
    final course = Course(id: 'c', name: 'Course');
    service.addCourse(course);
    final assignment = service.createAssignmentForCourse(
      courseId: 'c', assignmentId: 'a', title: 'Task',
      steps: [AssignmentStep(id: 's', title: 'Step')],
    );
    await tester.pumpWidget(MaterialApp(home: AssignmentStepsScreen(
      course: course, assignment: assignment, studyService: service,
      focusService: FocusService(studyService: service), onChanged: () {},
    )));
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();
    expect(find.text('Edit step'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('Delete step?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(assignment.steps, isEmpty);
  });
}
