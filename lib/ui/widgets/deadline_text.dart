import 'package:flutter/material.dart';

import '../../model/assignment.dart';

String formatDeadline(
  BuildContext context,
  Assignment assignment, {
  required DateTime now,
}) {
  final due = assignment.dueDate;
  if (due == null) return 'No due date';

  final localizations = MaterialLocalizations.of(context);
  final date = due.year == now.year
      ? localizations.formatMediumDate(due)
      : localizations.formatShortDate(due);
  final time = assignment.hasDueTime
      ? ' at ${TimeOfDay.fromDateTime(due).format(context).replaceAll(' ', '\u00a0')}'
      : '';
  if (assignment.isCompleted) return 'Due $date$time';
  if (!now.isBefore(assignment.deadline!)) {
    return 'Overdue since $date$time';
  }

  final today = DateTime(now.year, now.month, now.day);
  final dueDay = DateTime(due.year, due.month, due.day);
  if (dueDay == today) return 'Due today$time';
  if (dueDay == DateTime(now.year, now.month, now.day + 1)) {
    return 'Due tomorrow$time';
  }
  return 'Due $date$time';
}
