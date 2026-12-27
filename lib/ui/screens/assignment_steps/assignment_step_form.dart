import 'package:flutter/material.dart';

import '../../widgets/form_buttons.dart';

import '../../../model/assignment_step.dart';

class AssignmentStepForm extends StatefulWidget {
  final int defaultMinutes;
  final AssignmentStep? step;

  const AssignmentStepForm({super.key, this.defaultMinutes = 25, this.step});

  @override
  State<AssignmentStepForm> createState() => _AssignmentStepFormState();
}

class _AssignmentStepFormState extends State<AssignmentStepForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController titleController;
  late final TextEditingController minutesController;
  late final TextEditingController descriptionController;
  late final TextEditingController studyNotesController;
  bool isClosing = false;

  @override
  void initState() {
    super.initState();
    titleController = TextEditingController(text: widget.step?.title ?? '');
    descriptionController = TextEditingController(
      text: widget.step?.description ?? '',
    );
    studyNotesController = TextEditingController(
      text: widget.step?.studyNotes ?? '',
    );
    minutesController = TextEditingController(
      text: (widget.step?.estimatedMinutes ?? widget.defaultMinutes).toString(),
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    minutesController.dispose();
    descriptionController.dispose();
    studyNotesController.dispose();
    super.dispose();
  }

  String? validateTitle(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter a step name';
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
        existing.description = descriptionController.text.trim();
        existing.studyNotes = studyNotesController.text.trim();
        existing.estimatedMinutes = int.parse(minutesController.text);
        Navigator.pop(context, existing);
        return;
      }
      final step = AssignmentStep(
        id: 's_${DateTime.now().microsecondsSinceEpoch}',
        title: titleController.text.trim(),
        description: descriptionController.text.trim(),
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
          child: ListView(
            children: [
              const Text('Make this step small enough to start.'),
              const SizedBox(height: 20),
              Column(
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
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: descriptionController,
                    minLines: 3,
                    maxLines: 6,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Description (optional)',
                      hintText: 'What do you want to do in this step?',
                      alignLabelWithHint: true,
                    ),
                  ),
                  if (isEdit) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: studyNotesController,
                      minLines: 3,
                      maxLines: 6,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Study notes (optional)',
                        hintText: 'Notes you wrote while working on this step',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                  if (widget.step != null &&
                      widget.step!.sharedNotes.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Notes copied from other steps',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    for (final note in widget.step!.sharedNotes.values) ...[
                      const SizedBox(height: 8),
                      Text(
                        'From ${note.sourceTitle}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(note.text),
                    ],
                  ],
                  const SizedBox(height: 20),
                  FormButtons(onSave: onSave),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
