import 'package:flutter/material.dart';

import '../model/course.dart';
import '../service/focus_service.dart';
import '../service/study_service.dart';
import 'assignments_screen.dart';
import 'course_form.dart';

Color getCourseColor(CourseColor color) {
  switch (color) {
    case CourseColor.blue:
      return Colors.blue;
    case CourseColor.green:
      return Colors.green;
    case CourseColor.orange:
      return Colors.orange;
    case CourseColor.purple:
      return Colors.purple;
    case CourseColor.red:
      return Colors.red;
  }
}

class CoursesScreen extends StatelessWidget {
  final StudyService studyService;
  final FocusService focusService;
  final VoidCallback onChanged;

  const CoursesScreen({
    super.key,
    required this.studyService,
    required this.focusService,
    required this.onChanged,
  });

  Future<void> onAddCourse(BuildContext context) async {
    final newCourse = await Navigator.push<Course>(
      context,
      MaterialPageRoute(builder: (context) => const CourseForm()),
    );
    if (newCourse != null) {
      studyService.addCourse(newCourse);
      onChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final courses = studyService.courses;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Courses'),
        actions: [
          IconButton(
            onPressed: () => onAddCourse(context),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: courses.isEmpty
          ? const Center(child: Text('No courses yet. Tap + to add one.'))
          : ListView.builder(
              itemCount: courses.length,
              itemBuilder: (context, index) {
                final course = courses[index];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: getCourseColor(course.color),
                      radius: 10,
                    ),
                    title: Text(course.name),
                    subtitle: Text(
                      '${course.activeAssignments.length} active, ${course.totalPendingStepsCount} steps left',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () {
                        studyService.removeCourse(course.id);
                        onChanged();
                      },
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AssignmentsScreen(
                            course: course,
                            studyService: studyService,
                            focusService: focusService,
                            onChanged: onChanged,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}
