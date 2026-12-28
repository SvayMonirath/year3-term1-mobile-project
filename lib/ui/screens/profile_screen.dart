import 'package:flutter/material.dart';

import '../widgets/form_buttons.dart';

import '../../service/study_service.dart';

class ProfileScreen extends StatefulWidget {
  final StudyService studyService;
  final VoidCallback onChanged;
  final bool embedded;

  const ProfileScreen({
    super.key,
    required this.studyService,
    required this.onChanged,
    this.embedded = false,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController goalController;
  late final TextEditingController limitController;
  late final TextEditingController stepController;
  late final TextEditingController breakController;

  @override
  void initState() {
    super.initState();
    final p = widget.studyService.profile;
    goalController = TextEditingController(
      text: p.dailyStudyGoalMinutes.toString(),
    );
    limitController = TextEditingController(
      text: p.dailyWorkloadLimitMinutes.toString(),
    );
    stepController = TextEditingController(
      text: p.stepDurationMinutes.toString(),
    );
    breakController = TextEditingController(
      text: p.breakDurationMinutes.toString(),
    );
  }

  @override
  void dispose() {
    goalController.dispose();
    limitController.dispose();
    stepController.dispose();
    breakController.dispose();
    super.dispose();
  }

  void onSave() {
    final p = widget.studyService.profile;
    widget.studyService.updateProfile(
      dailyStudyGoalMinutes:
          int.tryParse(goalController.text) ?? p.dailyStudyGoalMinutes,
      dailyWorkloadLimitMinutes:
          int.tryParse(limitController.text) ?? p.dailyWorkloadLimitMinutes,
      stepDurationMinutes:
          int.tryParse(stepController.text) ?? p.stepDurationMinutes,
      breakDurationMinutes:
          int.tryParse(breakController.text) ?? p.breakDurationMinutes,
    );
    widget.onChanged();
    if (widget.embedded) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Settings saved')));
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F8F6),
        foregroundColor: const Color(0xFF242424),
        title: const Text(
          'Settings',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w600),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            const Text(
              'Study preferences',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: Color(0xFF242424),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Set a pace that works for you.',
              style: TextStyle(color: Color(0xFF60605E)),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: goalController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Daily goal (min)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: limitController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Daily workload limit (min)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: stepController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Default step length (min)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: breakController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Break length (min)',
              ),
            ),
            const SizedBox(height: 20),
            if (widget.embedded)
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: onSave,
                  child: const Text('Save settings'),
                ),
              )
            else
              FormButtons(onSave: onSave),
          ],
        ),
      ),
    );
  }
}
