import 'package:flutter_test/flutter_test.dart';

import 'package:mobile_project/main.dart';
import 'package:mobile_project/model/assignment.dart';
import 'package:mobile_project/model/assignment_step.dart';
import 'package:mobile_project/model/course.dart';
import 'package:mobile_project/service/focus_service.dart';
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
        AssignmentStep(id: 's1', title: 'Build home screen', estimatedMinutes: 1),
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
    expect(find.text('Nothing left to do. Add a course or step.'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('1 min'), findsWidgets);
  });
}
