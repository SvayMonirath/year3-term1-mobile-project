import 'package:flutter/material.dart';

import '../../service/recommended_action.dart';

class DailyGoalCard extends StatelessWidget {
  final int minutes;
  final int goal;

  const DailyGoalCard({
    super.key,
    required this.minutes,
    required this.goal,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
    );
  }
}

class TopRecommendationCard extends StatelessWidget {
  final RecommendedAction action;
  final String reason;
  final VoidCallback onAction;

  const TopRecommendationCard({
    super.key,
    required this.action,
    required this.reason,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
            action.needsStep ? action.assignmentTitle : action.step.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          if (!action.needsStep) ...[
            Text(
              'Assignment: ${action.assignmentTitle}',
              style: const TextStyle(
                color: Color(0xFFD3D3CE),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            action.courseName,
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
              if (!action.needsStep)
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
                      '${action.step.estimatedMinutes} min',
                      style: const TextStyle(color: Color(0xFFE3E3DC)),
                    ),
                  ],
                ),
              Text(
                reason,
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
              onPressed: onAction,
              icon: Icon(
                action.needsStep ? Icons.add : Icons.play_arrow_rounded,
              ),
              label: Text(
                action.needsStep ? 'Add a step' : 'Start focus',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AlternativeRecommendationCard extends StatelessWidget {
  final RecommendedAction action;
  final String reason;
  final VoidCallback onAction;

  const AlternativeRecommendationCard({
    super.key,
    required this.action,
    required this.reason,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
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
                    reason,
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
              onPressed: onAction,
              child: Text(
                action.needsStep ? 'Add a step' : 'Start',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
