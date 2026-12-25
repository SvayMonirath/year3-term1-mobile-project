import 'package:flutter/material.dart';

import '../../model/assignment.dart';
import '../../model/course.dart';
import '../../service/focus_service.dart';
import '../../service/recommended_action.dart';
import '../../service/study_service.dart';
import 'assignments/assignment_form.dart';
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

  void openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProfileScreen(
          studyService: widget.studyService,
          onChanged: refresh,
        ),
      ),
    );
  }

  void showStreakDialog() {
    final current = widget.focusService.getCurrentStudyStreakDays();
    final longest = widget.focusService.getLongestStudyStreakDays();
    final now = DateTime.now();
    final progress = (widget.focusService.getDailyGoalProgress(now) * 100)
        .round();
    final met = widget.focusService.isDailyGoalMet(now);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Study streak'),
        content: Text(
          'Current streak: $current days\n'
          'Longest streak: $longest days\n'
          'Today goal: $progress% (${met ? 'met' : 'in progress'})',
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

  Future<void> quickAdd() async {
    final courses = widget.studyService.courses;
    if (courses.isEmpty) {
      final course = await Navigator.push<Course>(
        context,
        MaterialPageRoute(builder: (context) => const CourseForm()),
      );
      if (!mounted || course == null) return;
      widget.studyService.addCourse(course);
      refresh();
      return;
    }

    final course = await showDialog<Course>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Pick course'),
        children: [
          for (final c in courses)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, c),
              child: Text(c.name),
            ),
        ],
      ),
    );
    if (!mounted || course == null) return;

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
      dueDate: assignment.dueDate,
      type: assignment.type,
    );
    refresh();
  }

  String pickReason(RecommendedAction action) {
    final due = action.dueDate;
    final now = DateTime.now();
    if (due != null) {
      final hours = due.difference(now).inHours;
      if (hours <= 0) return 'Overdue or due today';
      if (hours > 0 && hours <= 24) return 'Due within a day';
      if (hours > 24 && hours <= 72) return 'Due soon';
    }
    if (widget.focusService.isTaskInProgress(action.assignmentId)) {
      return 'Worked on recently';
    }
    return 'Next unfinished step';
  }

  Widget buildTodayTab() {
    final now = DateTime.now();
    final wins = widget.focusService.getTodayWins(relativeNow: now);
    final goal = widget.studyService.profile.dailyStudyGoalMinutes;
    final streak = widget.focusService.getCurrentStudyStreakDays(
      relativeNow: now,
    );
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
        title: const Text('Today'),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: quickAdd),
          IconButton(icon: const Icon(Icons.settings), onPressed: openProfile),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text(
                        '${wins.minutes}/$goal',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text('Minutes'),
                    ],
                  ),
                  Column(
                    children: [
                      Text(
                        '${wins.stepsDone}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text('Steps done'),
                    ],
                  ),
                  InkWell(
                    onTap: showStreakDialog,
                    child: Column(
                      children: [
                        Text(
                          '$streak',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text('Streak'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Recommended',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (picks.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Nothing left to do. Add a course or step.'),
            )
          else
            for (final action in picks)
              Card(
                child: ListTile(
                  title: Text(action.step.title),
                  subtitle: Text(
                    '${action.courseName} - ${action.assignmentTitle} (${action.step.estimatedMinutes} min)\n${pickReason(action)}',
                  ),
                  isThreeLine: true,
                  trailing: ElevatedButton(
                    onPressed: () => openTimer(action),
                    child: const Text('Start'),
                  ),
                ),
              ),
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
    ];

    return Scaffold(
      body: pages[currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (index) {
          setState(() {
            currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Today'),
          BottomNavigationBarItem(icon: Icon(Icons.book), label: 'Courses'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
        ],
      ),
    );
  }
}
