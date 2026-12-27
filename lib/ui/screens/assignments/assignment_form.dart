import 'package:flutter/material.dart';

import '../../widgets/form_buttons.dart';

import '../../../model/assignment.dart';

class AssignmentForm extends StatefulWidget {
  final String courseId;
  final Assignment? assignment;

  const AssignmentForm({super.key, required this.courseId, this.assignment});

  @override
  State<AssignmentForm> createState() => _AssignmentFormState();
}

class _AssignmentFormState extends State<AssignmentForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController titleController;
  late final TextEditingController notesController;
  late AssignmentType selectedType;
  DateTime? dueDate;
  bool hasDueTime = false;
  bool isClosing = false;

  @override
  void initState() {
    super.initState();
    titleController = TextEditingController(
      text: widget.assignment?.title ?? '',
    );
    notesController = TextEditingController(
      text: widget.assignment?.notes ?? '',
    );
    selectedType = widget.assignment?.type ?? AssignmentType.homework;
    dueDate = widget.assignment?.dueDate;
    hasDueTime = widget.assignment?.hasDueTime ?? false;
  }

  @override
  void dispose() {
    titleController.dispose();
    notesController.dispose();
    super.dispose();
  }

  String? validateTitle(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter an assignment title';
    }
    return null;
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final initial = dueDate ?? now;
    final earliest = DateTime(now.year - 1);
    final latest = DateTime(now.year + 5, 12, 31);
    final selectedDay = DateTime(initial.year, initial.month, initial.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDay,
      firstDate: selectedDay.isBefore(earliest) ? selectedDay : earliest,
      lastDate: selectedDay.isAfter(latest) ? selectedDay : latest,
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() {
        final previous = dueDate;
        dueDate = hasDueTime && previous != null
            ? DateTime(
                picked.year,
                picked.month,
                picked.day,
                previous.hour,
                previous.minute,
              )
            : picked;
      });
    }
  }

  Future<void> pickTime() async {
    final date = dueDate;
    if (date == null) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: hasDueTime ? TimeOfDay.fromDateTime(date) : TimeOfDay.now(),
    );
    if (!mounted || picked == null) return;
    setState(() {
      dueDate = DateTime(
        date.year,
        date.month,
        date.day,
        picked.hour,
        picked.minute,
      );
      hasDueTime = true;
    });
  }

  void onSave() {
    if (isClosing) return;
    if (_formKey.currentState!.validate()) {
      isClosing = true;
      final existing = widget.assignment;
      if (existing != null) {
        existing.title = titleController.text.trim();
        existing.notes = notesController.text.trim();
        existing.type = selectedType;
        existing.setDeadline(dueDate, hasTime: hasDueTime);
        Navigator.pop(context, existing);
        return;
      }
      final assignment = Assignment(
        id: 'a_${DateTime.now().microsecondsSinceEpoch}',
        courseId: widget.courseId,
        title: titleController.text.trim(),
        notes: notesController.text.trim(),
        type: selectedType,
        dueDate: dueDate,
        hasDueTime: hasDueTime,
      );
      Navigator.pop(context, assignment);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.assignment != null;
    String dateText = 'No due date';
    if (dueDate != null) {
      final localizations = MaterialLocalizations.of(context);
      dateText = dueDate!.year == DateTime.now().year
          ? localizations.formatMediumDate(dueDate!)
          : localizations.formatShortDate(dueDate!);
      if (hasDueTime) {
        dateText =
            '$dateText at ${TimeOfDay.fromDateTime(dueDate!).format(context).replaceAll(' ', '\u00a0')}';
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit assignment' : 'New assignment'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const Text('Add the details you need to get started.'),
              const SizedBox(height: 20),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Title'),
                    validator: validateTitle,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: notesController,
                    minLines: 3,
                    maxLines: 6,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                      alignLabelWithHint: true,
                      hintText: 'Add instructions or reminders',
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<AssignmentType>(
                    isExpanded: true,
                    initialValue: selectedType,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: AssignmentType.values.map((t) {
                      return DropdownMenuItem(value: t, child: Text(t.name));
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          selectedType = value;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(dueDate == null ? dateText : 'Due: $dateText'),
                      TextButton(
                        onPressed: pickDate,
                        child: const Text('Pick date'),
                      ),
                      if (dueDate != null) ...[
                        TextButton(
                          onPressed: pickTime,
                          child: Text(hasDueTime ? 'Change time' : 'Add time'),
                        ),
                        if (hasDueTime)
                          TextButton(
                            onPressed: () => setState(() {
                              final date = dueDate!;
                              dueDate = DateTime(
                                date.year,
                                date.month,
                                date.day,
                              );
                              hasDueTime = false;
                            }),
                            child: const Text('Clear time'),
                          ),
                        TextButton(
                          onPressed: () => setState(() {
                            dueDate = null;
                            hasDueTime = false;
                          }),
                          child: const Text('Clear date'),
                        ),
                      ],
                    ],
                  ),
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
