import 'package:flutter/material.dart';

import '../../widgets/form_buttons.dart';

import '../../../model/course.dart';

class CourseForm extends StatefulWidget {
  final Course? course;

  const CourseForm({super.key, this.course});

  @override
  State<CourseForm> createState() => _CourseFormState();
}

class _CourseFormState extends State<CourseForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController nameController;
  late CourseColor selectedColor;
  bool isClosing = false;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.course?.name ?? '');
    selectedColor = widget.course?.color ?? CourseColor.blue;
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter a course name';
    }
    return null;
  }

  void onSave() {
    if (isClosing) return;
    if (_formKey.currentState!.validate()) {
      isClosing = true;
      final existing = widget.course;
      final course =
          existing ??
          Course(
            id: 'c_${DateTime.now().microsecondsSinceEpoch}',
            name: nameController.text.trim(),
            color: selectedColor,
          );
      if (existing != null) {
        existing.name = nameController.text.trim();
        existing.color = selectedColor;
      }
      Navigator.pop(context, course);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.course != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit course' : 'New course')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const Text('Give your course a name and a color.'),
              const SizedBox(height: 20),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Course name'),
                    validator: validateName,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<CourseColor>(
                    isExpanded: true,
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
