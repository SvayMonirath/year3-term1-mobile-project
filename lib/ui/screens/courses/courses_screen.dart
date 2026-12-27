import 'package:flutter/material.dart';

import '../../widgets/delete_dialog.dart';
import '../../widgets/course_progress.dart';
import '../../widgets/item_options.dart';
import '../../widgets/swipe_delete_background.dart';

import '../../../model/course.dart';
import '../../../service/focus_service.dart';
import '../../../service/study_service.dart';
import '../assignments/assignments_screen.dart';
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
    if (!context.mounted) return;
    if (newCourse != null) {
      studyService.addCourse(newCourse);
      onChanged();
    }
  }

  Future<void> onEditCourse(BuildContext context, Course course) async {
    final updated = await Navigator.push<Course>(
      context,
      MaterialPageRoute(builder: (context) => CourseForm(course: course)),
    );
    if (!context.mounted) return;
    if (updated != null) {
      onChanged();
    }
  }

  Future<bool> confirmDeleteCourse(BuildContext context, Course course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => DeleteDialog(
        title: 'Delete course?',
        message:
            'Delete "${course.name}", its assignments, steps, and saved study history?',
      ),
    );
    return confirmed == true;
  }

  void deleteCourse(Course course) {
    studyService.removeCourse(course.id);
    focusService.removeSessionsForCourse(course.id);
    onChanged();
  }

  Future<void> onDeleteCourse(BuildContext context, Course course) async {
    final confirmed = await confirmDeleteCourse(context, course);
    if (!context.mounted || !confirmed) return;
    deleteCourse(course);
  }

  @override
  Widget build(BuildContext context) {
    final courses = studyService.courses;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F8F6),
        foregroundColor: const Color(0xFF242424),
        title: const Text(
          'Courses',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            onPressed: () => onAddCourse(context),
            tooltip: 'Add course',
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: courses.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('No courses yet.'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => onAddCourse(context),
                    child: const Text('Add course'),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 24),
              itemCount: courses.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Text(
                      'Choose a course to see your assignments.',
                      style: TextStyle(color: Color(0xFF60605E)),
                    ),
                  );
                }
                final course = courses[index - 1];
                final progress = CourseProgress(course);
                return Dismissible(
                  key: ValueKey('course_${course.id}'),
                  direction: DismissDirection.endToStart,
                  background: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: SwipeDeleteBackground(),
                  ),
                  confirmDismiss: (_) => confirmDeleteCourse(context, course),
                  onDismissed: (_) => deleteCourse(course),
                  child: Card(
                    color: const Color(0xFFF0F0EC),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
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
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 10, 16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.menu_book_outlined,
                                color: getCourseColor(course.color),
                                size: 23,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    course.name,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF242424),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${progress.active.length} active ${progress.active.length == 1 ? 'assignment' : 'assignments'} · ${progress.stepsLeft} ${progress.stepsLeft == 1 ? 'step' : 'steps'} left',
                                    style: const TextStyle(
                                      color: Color(0xFF60605E),
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ItemOptions(
                              label: 'Course options',
                              onEdit: () => onEditCourse(context, course),
                              onDelete: () => onDeleteCourse(context, course),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
