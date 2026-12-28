import 'package:flutter/material.dart';

import '../../model/assignment.dart';
import '../../model/assignment_step.dart';
import '../../model/course.dart';
import '../../service/focus_service.dart';
import '../../service/study_service.dart';
import '../widgets/home_bottom_nav.dart';
import '../widgets/quick_add_flow.dart';
import 'assignment_steps/assignment_step_form.dart';
import 'assignments/assignment_form.dart';
import 'courses/course_form.dart';
import 'courses/courses_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class MainScreen extends StatefulWidget {
  final StudyService studyService;
  final FocusService focusService;

  const MainScreen({
    super.key,
    required this.studyService,
    required this.focusService,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int currentIndex = 0;

  void refresh() {
    setState(() {});
  }

  Future<void> addCourse() async {
    final course = await Navigator.push<Course>(
      context,
      MaterialPageRoute(builder: (context) => const CourseForm()),
    );
    if (course == null) return;
    widget.studyService.addCourse(course);
    refresh();
  }

  Future<void> addAssignmentForCourse(String courseId) async {
    final assignment = await Navigator.push<Assignment>(
      context,
      MaterialPageRoute(
        builder: (context) => AssignmentForm(courseId: courseId),
      ),
    );
    if (assignment == null) return;
    widget.studyService.createAssignmentForCourse(
      courseId: courseId,
      assignmentId: assignment.id,
      title: assignment.title,
      notes: assignment.notes,
      dueDate: assignment.dueDate,
      hasDueTime: assignment.hasDueTime,
      type: assignment.type,
    );
    refresh();
  }

  Future<void> addStepForAssignment(String assignmentId) async {
    final step = await Navigator.push<AssignmentStep>(
      context,
      MaterialPageRoute(
        builder: (context) => AssignmentStepForm(
          defaultMinutes: widget.studyService.profile.stepDurationMinutes,
        ),
      ),
    );
    if (step == null) return;
    widget.studyService.addStepToAssignment(
      assignmentId: assignmentId,
      stepId: step.id,
      title: step.title,
      estimatedMinutes: step.estimatedMinutes,
      description: step.description,
    );
    refresh();
  }

  Future<void> quickAdd() {
    return showQuickAddFlow(
      context: context,
      studyService: widget.studyService,
      onAddCourse: addCourse,
      onAddAssignment: addAssignmentForCourse,
      onAddStep: addStepForAssignment,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        studyService: widget.studyService,
        focusService: widget.focusService,
        onChanged: refresh,
        onAddCourse: addCourse,
        onAddStep: addStepForAssignment,
      ),
      CoursesScreen(
        studyService: widget.studyService,
        focusService: widget.focusService,
        onChanged: refresh,
      ),
      HistoryScreen(
        studyService: widget.studyService,
        focusService: widget.focusService,
      ),
      ProfileScreen(
        studyService: widget.studyService,
        onChanged: refresh,
        embedded: true,
      ),
    ];

    return Scaffold(
      body: pages[currentIndex],
      bottomNavigationBar: HomeBottomNav(
        currentIndex: currentIndex,
        onSelect: (index) => setState(() => currentIndex = index),
        onQuickAdd: quickAdd,
      ),
    );
  }
}
