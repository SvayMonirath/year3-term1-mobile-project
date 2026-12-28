import 'package:flutter/material.dart';

import '../../service/focus_service.dart';
import '../../service/recommended_action.dart';
import '../../service/study_service.dart';
import '../widgets/deadline_text.dart';
import '../widgets/today_cards.dart';
import 'study_session/timer_screen.dart';

class HomeScreen extends StatelessWidget {
  final StudyService studyService;
  final FocusService focusService;
  final VoidCallback onChanged;
  final Future<void> Function() onAddCourse;
  final Future<void> Function(String assignmentId) onAddStep;

  const HomeScreen({
    super.key,
    required this.studyService,
    required this.focusService,
    required this.onChanged,
    required this.onAddCourse,
    required this.onAddStep,
  });

  void openTimer(BuildContext context, RecommendedAction action) {
    if (action.needsStep) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TimerScreen(
          focusService: focusService,
          action: action,
          onChanged: onChanged,
        ),
      ),
    );
  }

  String recommendationReason(
    BuildContext context,
    RecommendedAction action,
    DateTime now,
  ) {
    final assignment = studyService.findAssignmentById(action.assignmentId);
    if (assignment == null) return action.reasons.join(' · ');
    return [
      formatDeadline(context, assignment, now: now),
      ...action.reasons.skip(1),
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final minutes = focusService.getDailyStudyMinutes(now);
    final goal = studyService.profile.dailyStudyGoalMinutes;
    final picks = focusService.getTopRecommendedSteps(
      limit: 3,
      relativeNow: now,
    );
    final overloaded = studyService.isWorkloadOverloaded(
      now,
      includeOverdue: true,
    );
    final workload = studyService.calculateDailyWorkloadMinutes(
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
                      studyService.courses.isEmpty
                          ? 'Start with a course'
                          : 'No steps ready yet',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      studyService.courses.isEmpty
                          ? 'Add a course, then break your assignments into small steps.'
                          : 'Add an assignment or step, or check your courses.',
                    ),
                    if (studyService.courses.isEmpty) ...[
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: onAddCourse,
                        child: const Text('Add course'),
                      ),
                    ],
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
              reason: recommendationReason(context, picks.first, now),
              onAction: () => picks.first.needsStep
                  ? onAddStep(picks.first.assignmentId)
                  : openTimer(context, picks.first),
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
                  reason: recommendationReason(context, action, now),
                  onAction: () => action.needsStep
                      ? onAddStep(action.assignmentId)
                      : openTimer(context, action),
                ),
            ],
          ],
        ],
      ),
    );
  }
}
