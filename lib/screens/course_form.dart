import 'package:flutter/material.dart';

import '../model/course.dart';

class CourseForm extends StatefulWidget {
  const CourseForm({super.key});

  @override
  State<CourseForm> createState() => _CourseFormState();
}

class _CourseFormState extends State<CourseForm> {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  CourseColor selectedColor = CourseColor.blue;
  bool isClosing = false;

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'need name';
    }
    return null;
  }

  void onSave() {
    if (isClosing) return;
    if (_formKey.currentState!.validate()) {
      isClosing = true;
      final course = Course(
        id: 'c_${DateTime.now().microsecondsSinceEpoch}',
        name: nameController.text.trim(),
        color: selectedColor,
      );
      Navigator.pop(context, course);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New course')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Course name'),
                validator: validateName,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<CourseColor>(
                initialValue: selectedColor,
                decoration: const InputDecoration(labelText: 'Color'),
                items: CourseColor.values.map((c) {
                  return DropdownMenuItem(value: c, child: Text(c.name));
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      selectedColor = value;
                    });
                  }
                },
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
