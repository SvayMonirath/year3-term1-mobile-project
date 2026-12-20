import 'package:flutter/material.dart';

import '../service/focus_service.dart';
import '../service/recommended_action.dart';
import '../service/study_service.dart';
import 'courses_screen.dart';
import 'history_screen.dart';
import 'timer_screen.dart';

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

  Widget buildTodayTab() {
    final wins = widget.focusService.getTodayWins();
    final goal = widget.studyService.profile.dailyStudyGoalMinutes;
    final streak = widget.focusService.getCurrentStudyStreakDays();
    final picks = widget.focusService.getTopRecommendedSteps(limit: 3);

    return Scaffold(
      appBar: AppBar(title: const Text('Today')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
                  Column(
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
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Up next',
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
                    '${action.courseName} - ${action.assignmentTitle} (${action.step.estimatedMinutes} min)',
                  ),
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
