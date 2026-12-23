import 'package:flutter/material.dart';

import '../model/assignment_step.dart';

class StepForm extends StatefulWidget {
  final int defaultMinutes;
  final AssignmentStep? step;

  const StepForm({super.key, this.defaultMinutes = 25, this.step});

  @override
  State<StepForm> createState() => _StepFormState();
}

class _StepFormState extends State<StepForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController titleController;
  late final TextEditingController minutesController;
  bool isClosing = false;

  @override
  void initState() {
    super.initState();
    titleController = TextEditingController(text: widget.step?.title ?? '');
    minutesController = TextEditingController(
      text: (widget.step?.estimatedMinutes ?? widget.defaultMinutes).toString(),
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    minutesController.dispose();
    super.dispose();
  }

  String? validateTitle(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'need title';
    }
    return null;
  }

  String? validateMinutes(String? value) {
    final minutes = int.tryParse(value ?? '');
    if (minutes == null) {
      return 'need number';
    }
    if (minutes <= 0 || minutes > AssignmentStep.maxMinutes) {
      return 'must be 1 to ${AssignmentStep.maxMinutes}';
    }
    return null;
  }

  void onSave() {
    if (isClosing) return;
    if (_formKey.currentState!.validate()) {
      isClosing = true;
      final existing = widget.step;
      if (existing != null) {
        existing.title = titleController.text.trim();
        existing.estimatedMinutes = int.parse(minutesController.text);
        Navigator.pop(context, existing);
        return;
      }
      final step = AssignmentStep(
        id: 's_${DateTime.now().microsecondsSinceEpoch}',
        title: titleController.text.trim(),
        estimatedMinutes: int.parse(minutesController.text),
      );
      Navigator.pop(context, step);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.step != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit step' : 'New step')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Step title'),
                validator: validateTitle,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: minutesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Minutes'),
                validator: validateMinutes,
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
