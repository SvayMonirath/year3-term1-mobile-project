import 'assignment_step.dart';

enum AssignmentType { homework, project, exam }

class Assignment {
  final String _id;
  final String _courseId;
  String _title;
  String notes;
  DateTime? _dueDate;
  bool _hasDueTime;
  AssignmentType type;
  bool _isCompleted;
  final List<AssignmentStep> _steps;

  Assignment({
    required String id,
    required String courseId,
    required String title,
    this.notes = '',
    DateTime? dueDate,
    bool? hasDueTime,
    this.type = AssignmentType.homework,
    this._isCompleted = false,
    List<AssignmentStep>? steps,
  }) : _dueDate = dueDate,
       _hasDueTime = hasDueTime ?? _inferDueTime(dueDate),
       _id = id.trim(),
       _courseId = courseId.trim(),
       _title = title.trim(),
       _steps = steps != null ? List<AssignmentStep>.from(steps) : [] {
    if (_dueDate == null && _hasDueTime) {
      throw ArgumentError('a due time requires a due date');
    }
    if (_id.isEmpty) {
      throw ArgumentError('assignment id cannot be empty');
    }
    if (_courseId.isEmpty) {
      throw ArgumentError('course id cannot be empty');
    }
    if (_title.isEmpty) {
      throw ArgumentError('assignment title cannot be empty');
    }
  }

  String get id => _id;
  String get courseId => _courseId;
  String get title => _title;
  bool get isCompleted => _isCompleted;

  List<AssignmentStep> get steps => List.unmodifiable(_steps);

  static bool _inferDueTime(DateTime? value) =>
      value != null &&
      (value.hour != 0 ||
          value.minute != 0 ||
          value.second != 0 ||
          value.millisecond != 0 ||
          value.microsecond != 0);

  DateTime? get dueDate => _dueDate;
  bool get hasDueTime => _hasDueTime;

  set dueDate(DateTime? value) =>
      setDeadline(value, hasTime: _inferDueTime(value));

  void setDeadline(DateTime? value, {required bool hasTime}) {
    if (value == null && hasTime) {
      throw ArgumentError('a due time requires a due date');
    }
    _dueDate = value;
    _hasDueTime = hasTime;
  }

  DateTime? get deadline {
    final due = _dueDate;
    if (due == null) return null;
    if (!_hasDueTime) return DateTime(due.year, due.month, due.day + 1);
    return due;
  }

  bool get isOverdue =>
      !_isCompleted && deadline != null && !DateTime.now().isBefore(deadline!);

  set title(String newTitle) {
    final cleaned = newTitle.trim();
    if (cleaned.isEmpty) {
      throw ArgumentError('assignment title cannot be empty');
    }
    _title = cleaned;
  }

  void addStep(AssignmentStep step) {
    if (_isCompleted) {
      throw StateError('cannot add steps to a completed assignment');
    }
    final alreadyExists = _steps.any((s) => s.id == step.id);
    if (alreadyExists) {
      throw ArgumentError('step id already exists');
    }
    _steps.add(step);
  }

  bool removeStep(String stepId) {
    final index = _steps.indexWhere((s) => s.id == stepId);
    if (index != -1) {
      _steps.removeAt(index);
      return true;
    }
    return false;
  }

  void reorderStep(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= _steps.length) {
      throw RangeError.index(oldIndex, _steps, 'oldIndex');
    }
    if (newIndex < 0 || newIndex >= _steps.length) {
      throw RangeError.index(newIndex, _steps, 'newIndex');
    }
    final step = _steps.removeAt(oldIndex);
    _steps.insert(newIndex, step);
  }

  double get progress {
    if (_steps.isEmpty) {
      return _isCompleted ? 1.0 : 0.0;
    }
    var completedCount = 0;
    for (final step in _steps) {
      if (step.isCompleted) completedCount++;
    }
    return completedCount / _steps.length;
  }

  List<AssignmentStep> get pendingSteps {
    final pending = <AssignmentStep>[];
    for (final step in _steps) {
      if (!step.isCompleted) pending.add(step);
    }
    return pending;
  }

  int get remainingMinutes {
    var total = 0;
    for (final step in pendingSteps) {
      total += step.estimatedMinutes;
    }
    return total;
  }

  void completeAll() {
    _isCompleted = true;
    for (final step in _steps) {
      step.complete();
    }
  }

  void uncomplete() {
    _isCompleted = false;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Assignment && other._id == _id;
  }

  @override
  int get hashCode => _id.hashCode;

  @override
  String toString() {
    return 'Assignment(id: $_id, title: $_title, type: ${type.name}, due: $dueDate, done: $_isCompleted, steps: ${_steps.length})';
  }
}
