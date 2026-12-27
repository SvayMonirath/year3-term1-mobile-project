import 'package:flutter/material.dart';

import '../../model/assignment.dart';
import '../../model/assignment_step.dart';
import '../../model/course.dart';
import '../../service/focus_service.dart';
import '../../service/recommended_action.dart';
import '../../service/study_service.dart';
import '../widgets/deadline_text.dart';
import 'assignments/assignment_form.dart';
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
    if (!mounted || confirmed != true) return;
    openTimer(action);
  }

  void showStreakDialog() {
    final current = widget.focusService.getCurrentStudyStreakDays();
    final longest = widget.focusService.getLongestStudyStreakDays();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Study streak'),
        content: Text(
          'Current streak: $current days\n'
          'Longest streak: $longest days',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> addCourse() async {
    final course = await Navigator.push<Course>(
      context,
      MaterialPageRoute(builder: (context) => const CourseForm()),
    );
    if (!mounted || course == null) return;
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
    if (!mounted || step == null) return;
    widget.studyService.addStepToAssignment(
      assignmentId: assignmentId,
      stepId: step.id,
      title: step.title,
      estimatedMinutes: step.estimatedMinutes,
      description: step.description,
    );
    refresh();
  }

  Future<void> quickAdd() async {
    final courses = widget.studyService.courses;
    if (courses.isEmpty) {
      await addCourse();
      return;
    }
    final type = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Add to your coursework'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'assignment'),
            child: const Text('Assignment'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'step'),
            child: const Text('Step'),
          ),
        ],
      ),
    );
    if (!mounted || type == null) return;
    final choices = type == 'step'
        ? courses
              .where((course) => course.activeAssignments.isNotEmpty)
              .toList()
        : courses;
    if (choices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add an assignment before adding a step.'),
        ),
      );
      return;
    }
    final course = choices.length == 1
        ? choices.first
        : await showDialog<Course>(
            context: context,
            builder: (context) => SimpleDialog(
              title: const Text('Choose course'),
              children: [
                for (final c in choices)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(context, c),
                    child: Text(c.name),
                  ),
              ],
            ),
          );
    if (!mounted || course == null) return;
    if (type == 'assignment') {
      final assignment = await Navigator.push<Assignment>(
        context,
        MaterialPageRoute(
          builder: (context) => AssignmentForm(courseId: course.id),
        ),
      );
      if (!mounted || assignment == null) return;
      widget.studyService.createAssignmentForCourse(
        courseId: course.id,
        assignmentId: assignment.id,
        title: assignment.title,
        notes: assignment.notes,
        dueDate: assignment.dueDate,
        hasDueTime: assignment.hasDueTime,
        type: assignment.type,
      );
    } else {
      final assignments = course.activeAssignments;
      final assignment = assignments.length == 1
          ? assignments.first
          : await showDialog<Assignment>(
              context: context,
              builder: (context) => SimpleDialog(
                title: const Text('Choose assignment'),
                children: [
                  for (final a in assignments)
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, a),
                      child: Text(a.title),
                    ),
                ],
              ),
            );
      if (!mounted || assignment == null) return;
      await addStepForAssignment(assignment.id);
      return;
    }
    refresh();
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
        actions: [
          IconButton(
            tooltip: 'Study streak',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: const Icon(Icons.local_fire_department_outlined),
            onPressed: showStreakDialog,
          ),
        ],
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
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        children: const [
                          Icon(
                            Icons.timelapse_rounded,
                            color: Color(0xFF667329),
                            size: 22,
                          ),
                          Text(
                            'Daily goal',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF242424),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '$minutes / $goal min',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF58534D),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (minutes / goal).clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: const Color(0xFFE9E9E5),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF9EAE4A),
                    ),
                  ),
                ),
              ],
            ),
          ),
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
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Top recommendation',
                    style: TextStyle(
                      color: Color(0xFF242424),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF242424),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    picks.first.needsStep
                        ? picks.first.assignmentTitle
                        : picks.first.step.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (!picks.first.needsStep) ...[
                    Text(
                      'Assignment: ${picks.first.assignmentTitle}',
                      style: const TextStyle(
                        color: Color(0xFFD3D3CE),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    picks.first.courseName,
                    style: const TextStyle(
                      color: Color(0xFFD3D3CE),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 14,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (!picks.first.needsStep)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.schedule,
                              size: 17,
                              color: Color(0xFFCEDD80),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${picks.first.step.estimatedMinutes} min',
                              style: const TextStyle(color: Color(0xFFE3E3DC)),
                            ),
                          ],
                        ),
                      Text(
                        recommendationReason(picks.first, now),
                        style: const TextStyle(color: Color(0xFFE3E3DC)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFCEDD80),
                        foregroundColor: const Color(0xFF242424),
                        elevation: 0,
                        minimumSize: const Size(48, 48),
                        visualDensity: VisualDensity.standard,
                      ),
                      onPressed: () => picks.first.needsStep
                          ? addStepForAssignment(picks.first.assignmentId)
                          : openTimer(picks.first),
                      icon: Icon(
                        picks.first.needsStep
                            ? Icons.add
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(
                        picks.first.needsStep ? 'Add a step' : 'Start focus',
                      ),
                    ),
                  ),
                ],
              ),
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
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEEEEC),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                action.assignmentTitle,
                                style: const TextStyle(
                                  color: Color(0xFF292722),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                action.needsStep
                                    ? 'Add a step to get started'
                                    : 'Step: ${action.step.title}',
                                style: const TextStyle(
                                  color: Color(0xFF56514C),
                                  fontSize: 13,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                action.needsStep
                                    ? action.courseName
                                    : '${action.courseName} · ${action.step.estimatedMinutes} min',
                                style: const TextStyle(
                                  color: Color(0xFF56514C),
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                recommendationReason(action, now),
                                style: const TextStyle(
                                  color: Color(0xFF56514C),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF242424),
                            backgroundColor: Colors.white,
                            minimumSize: const Size(48, 48),
                            visualDensity: VisualDensity.standard,
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () => confirmAlternative(action),
                          child: Text(
                            action.needsStep ? 'Add a step' : 'Start',
                          ),
                        ),
                      ],
                    ),
                  ),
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
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
          child: Material(
            color: const Color(0xFF242424),
            borderRadius: BorderRadius.circular(36),
            clipBehavior: Clip.antiAlias,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final labelWidth = (constraints.maxWidth - 64) / 4 - 4;
                var labelHeight = 0.0;
                for (final label in [
                  'Home',
                  'Courses',
                  'History',
                  'Settings',
                ]) {
                  final painter = TextPainter(
                    text: TextSpan(
                      text: label,
                      style: DefaultTextStyle.of(context).style.merge(
                        const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    textDirection: Directionality.of(context),
                    textScaler: MediaQuery.textScalerOf(context),
                    textAlign: TextAlign.center,
                  )..layout(maxWidth: labelWidth);
                  if (painter.height > labelHeight) {
                    labelHeight = painter.height;
                  }
                  painter.dispose();
                }
                final iconHeight = MediaQuery.textScalerOf(context).scale(23);
                final barHeight = (iconHeight + 4 + labelHeight + 16).clamp(
                  72.0,
                  double.infinity,
                );
                return SizedBox(
                  height: barHeight,
                  child: Row(
                    children: [
                      _navigationItem(
                        0,
                        Icons.home_outlined,
                        Icons.home,
                        'Home',
                      ),
                      _navigationItem(
                        1,
                        Icons.menu_book_outlined,
                        Icons.menu_book,
                        'Courses',
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            color: Color(0xFFCEDD80),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            tooltip: 'Quick add',
                            onPressed: quickAdd,
                            color: const Color(0xFF242424),
                            icon: const Icon(Icons.add),
                            iconSize: 28,
                            constraints: const BoxConstraints(
                              minWidth: 52,
                              minHeight: 52,
                            ),
                          ),
                        ),
                      ),
                      _navigationItem(
                        2,
                        Icons.history_outlined,
                        Icons.history,
                        'History',
                      ),
                      _navigationItem(
                        3,
                        Icons.settings_outlined,
                        Icons.settings,
                        'Settings',
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _navigationItem(
    int index,
    IconData icon,
    IconData selectedIcon,
    String label,
  ) {
    final selected = currentIndex == index;
    final color = selected ? const Color(0xFF242424) : const Color(0xFFE2E2E2);
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
          child: Material(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(28),
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: () => setState(() => currentIndex = index),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(selected ? selectedIcon : icon, size: 23, color: color),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
