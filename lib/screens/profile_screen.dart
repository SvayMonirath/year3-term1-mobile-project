import 'package:flutter/material.dart';

import '../service/study_service.dart';

class ProfileScreen extends StatefulWidget {
  final StudyService studyService;
  final VoidCallback onChanged;

  const ProfileScreen({
    super.key,
    required this.studyService,
    required this.onChanged,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController goalController;
  late final TextEditingController limitController;
  late final TextEditingController stepController;
  late final TextEditingController breakController;
  bool isClosing = false;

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

  String? validateRange(String? value, int min, int max) {
    final n = int.tryParse(value ?? '');
    if (n == null) return 'need number';
    if (n < min || n > max) return 'must be $min to $max';
    return null;
  }

  void onSave() {
    if (isClosing) return;
    if (_formKey.currentState!.validate()) {
      isClosing = true;
      widget.studyService.updateProfile(
        dailyStudyGoalMinutes: int.parse(goalController.text),
        dailyWorkloadLimitMinutes: int.parse(limitController.text),
        stepDurationMinutes: int.parse(stepController.text),
        breakDurationMinutes: int.parse(breakController.text),
      );
      widget.onChanged();
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Goals')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: goalController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Daily goal (min)',
                ),
                validator: (v) => validateRange(v, 15, 720),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: limitController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Daily workload limit (min)',
                ),
                validator: (v) {
                  final err = validateRange(v, 15, 720);
                  if (err != null) return err;
                  final goal = int.tryParse(goalController.text) ?? 0;
                  final limit = int.parse(v!);
                  if (limit < goal) return 'must be at least $goal';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: stepController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Default step length (min)',
                ),
                validator: (v) => validateRange(v, 5, 120),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: breakController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Break length (min)',
                ),
                validator: (v) => validateRange(v, 1, 60),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(onPressed: onSave, child: const Text('Save')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
