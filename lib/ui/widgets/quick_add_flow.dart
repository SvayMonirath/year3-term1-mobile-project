import 'package:flutter/material.dart';

import '../../model/assignment.dart';
import '../../model/course.dart';
import '../../service/study_service.dart';

Future<void> showQuickAddFlow({
  required BuildContext context,
  required StudyService studyService,
  required Future<void> Function() onAddCourse,
  required Future<void> Function(String courseId) onAddAssignment,
  required Future<void> Function(String assignmentId) onAddStep,
}) async {
  final courses = studyService.courses;
  if (courses.isEmpty) {
    await onAddCourse();
    return;
  }

  final type = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Add to your coursework'),
      children: [
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, 'assignment'),
          child: const Text('Assignment'),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, 'step'),
          child: const Text('Step'),
        ),
      ],
    ),
  );
  if (type == null || !context.mounted) return;

  final choices = type == 'step'
      ? courses.where((course) => course.activeAssignments.isNotEmpty).toList()
      : courses;
  if (choices.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Add an assignment before adding a step.'),
      ),
    );
    return;
  }

  final course = choices.length == 1
      ? choices.first
      : await showDialog<Course>(
          context: context,
          builder: (context) => SimpleDialog(
            title: const Text('Choose course'),
            children: [
              for (final c in choices)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, c),
                  child: Text(c.name),
                ),
            ],
          ),
        );
  if (course == null || !context.mounted) return;

  if (type == 'assignment') {
    await onAddAssignment(course.id);
    return;
  }

  final assignments = course.activeAssignments;
  final assignment = assignments.length == 1
      ? assignments.first
      : await showDialog<Assignment>(
          context: context,
          builder: (context) => SimpleDialog(
            title: const Text('Choose assignment'),
            children: [
              for (final a in assignments)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, a),
                  child: Text(a.title),
                ),
            ],
          ),
        );
  if (assignment == null) return;
  await onAddStep(assignment.id);
}
