import 'package:flutter/material.dart';

import '../../model/assignment_step.dart';
import '../../model/course.dart';
import '../../service/focus_service.dart';
import '../../service/recommended_action.dart';
import '../../service/study_service.dart';
import '../widgets/deadline_text.dart';
import '../widgets/home_bottom_nav.dart';
import '../widgets/quick_add_flow.dart';
import '../widgets/today_cards.dart';
import 'assignment_steps/assignment_step_form.dart';
import 'courses/course_form.dart';
import 'courses/courses_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import 'study_session/timer_screen.dart';

class HomeScreen extends StatefulWidget {
  final StudyService studyService;
  final FocusService focusService;

  const HomeScreen({
    super.key,
    required this.studyService,
    required this.focusService,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int currentIndex = 0;

  void refresh() {
    setState(() {});
  }

  void openTimer(RecommendedAction action) {
    if (action.needsStep) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TimerScreen(
          focusService: widget.focusService,
          action: action,
          onChanged: refresh,
        ),
      ),
    );
  }

  Future<void> confirmAlternative(RecommendedAction action) async {
    if (action.needsStep) {
      await addStepForAssignment(action.assignmentId);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Start this step?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              action.step.title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text('Assignment: ${action.assignmentTitle}'),
            Text('Course: ${action.courseName}'),
            Text('${action.step.estimatedMinutes} min'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Start focus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    openTimer(action);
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
      onAddStep: addStepForAssignment,
      onChanged: refresh,
    );
  }

  String recommendationReason(RecommendedAction action, DateTime now) {
    final assignment = widget.studyService.findAssignmentById(
      action.assignmentId,
    );
    if (assignment == null) return action.reasons.join(' · ');
    return [
      formatDeadline(context, assignment, now: now),
      ...action.reasons.skip(1),
    ].join(' · ');
  }

  Widget buildTodayTab() {
    final now = DateTime.now();
    final minutes = widget.focusService.getDailyStudyMinutes(now);
    final goal = widget.studyService.profile.dailyStudyGoalMinutes;
    final picks = widget.focusService.getTopRecommendedSteps(
      limit: 3,
      relativeNow: now,
    );
    final overloaded = widget.studyService.isWorkloadOverloaded(
      now,
      includeOverdue: true,
    );
    final workload = widget.studyService.calculateDailyWorkloadMinutes(
      now,
      includeOverdue: true,
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F8F6),
        foregroundColor: const Color(0xFF242424),
        title: const Text(
          'Study Focus',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w600,
            color: Color(0xFF242424),
          ),
        ),
      ),
      backgroundColor: const Color(0xFFF8F8F6),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          if (overloaded)
            Card(
              color: Colors.orange.shade100,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  'Heavy workload today ($workload min left). Start with one small step.',
                ),
              ),
            ),
          DailyGoalCard(minutes: minutes, goal: goal),
          const SizedBox(height: 30),
          if (picks.isEmpty)
            Card(
              color: const Color(0xFFF0F0EC),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.studyService.courses.isEmpty
                          ? 'Start with a course'
                          : 'No steps ready yet',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.studyService.courses.isEmpty
                          ? 'Add a course, then break your assignments into small steps.'
                          : 'Add an assignment or step, or check your courses.',
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: widget.studyService.courses.isEmpty
                          ? addCourse
                          : quickAdd,
                      child: Text(
                        widget.studyService.courses.isEmpty
                            ? 'Add course'
                            : 'Add coursework',
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            const Text(
              'Top recommendation',
              style: TextStyle(
                color: Color(0xFF242424),
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            TopRecommendationCard(
              action: picks.first,
              reason: recommendationReason(picks.first, now),
              onAction: () => picks.first.needsStep
                  ? addStepForAssignment(picks.first.assignmentId)
                  : openTimer(picks.first),
            ),
            if (picks.length > 1) ...[
              const SizedBox(height: 28),
              Text(
                'Other recommendations',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              for (final action in picks.skip(1))
                AlternativeRecommendationCard(
                  action: action,
                  reason: recommendationReason(action, now),
                  onAction: () => confirmAlternative(action),
                ),
            ],
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      buildTodayTab(),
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
