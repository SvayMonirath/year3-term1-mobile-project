import 'package:flutter/material.dart';

import '../model/assignment.dart';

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
  late AssignmentType selectedType;
  DateTime? dueDate;
  bool isClosing = false;

  @override
  void initState() {
    super.initState();
    titleController = TextEditingController(
      text: widget.assignment?.title ?? '',
    );
    selectedType = widget.assignment?.type ?? AssignmentType.homework;
    dueDate = widget.assignment?.dueDate;
  }

  @override
  void dispose() {
    titleController.dispose();
    super.dispose();
  }

  String? validateTitle(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'need title';
    }
    return null;
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() {
        dueDate = picked;
      });
    }
  }

  void onSave() {
    if (isClosing) return;
    if (_formKey.currentState!.validate()) {
      isClosing = true;
      final existing = widget.assignment;
      if (existing != null) {
        existing.title = titleController.text.trim();
        existing.type = selectedType;
        existing.dueDate = dueDate;
        Navigator.pop(context, existing);
        return;
      }
      final assignment = Assignment(
        id: 'a_${DateTime.now().microsecondsSinceEpoch}',
        courseId: widget.courseId,
        title: titleController.text.trim(),
        type: selectedType,
        dueDate: dueDate,
      );
      Navigator.pop(context, assignment);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.assignment != null;
    final dateText = dueDate == null
        ? 'No due date'
        : '${dueDate!.year}-${dueDate!.month.toString().padLeft(2, '0')}-${dueDate!.day.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit assignment' : 'New assignment'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: validateTitle,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<AssignmentType>(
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
              Row(
                children: [
                  Text('Due: $dateText'),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: pickDate,
                    child: const Text('Pick date'),
                  ),
                  if (dueDate != null)
                    TextButton(
                      onPressed: () {
                        setState(() {
                          dueDate = null;
                        });
                      },
                      child: const Text('Clear'),
                    ),
                ],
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
