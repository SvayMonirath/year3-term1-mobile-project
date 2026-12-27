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
      if (widget.embedded) {
        setState(() => isClosing = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Settings saved')));
      } else {
        Navigator.pop(context);
      }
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
        child: Form(
          key: _formKey,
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
      ),
    );
  }
}
