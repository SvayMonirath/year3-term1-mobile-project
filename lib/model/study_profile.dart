class StudyProfile {
  int dailyStudyGoalMinutes;
  int dailyWorkloadLimitMinutes;
  int stepDurationMinutes;
  int breakDurationMinutes;

  StudyProfile({
    this.dailyStudyGoalMinutes = 120,
    int? dailyWorkloadLimitMinutes,
    this.stepDurationMinutes = 25,
    this.breakDurationMinutes = 5,
  }) : dailyWorkloadLimitMinutes = dailyWorkloadLimitMinutes ?? 240 {
    if (dailyStudyGoalMinutes > this.dailyWorkloadLimitMinutes) {
      this.dailyWorkloadLimitMinutes = dailyStudyGoalMinutes;
    }
  }

  void update({
    int? dailyStudyGoalMinutes,
    int? dailyWorkloadLimitMinutes,
    int? stepDurationMinutes,
    int? breakDurationMinutes,
  }) {
    this.dailyStudyGoalMinutes =
        dailyStudyGoalMinutes ?? this.dailyStudyGoalMinutes;
    this.dailyWorkloadLimitMinutes =
        dailyWorkloadLimitMinutes ?? this.dailyWorkloadLimitMinutes;
    if (this.dailyStudyGoalMinutes > this.dailyWorkloadLimitMinutes) {
      this.dailyWorkloadLimitMinutes = this.dailyStudyGoalMinutes;
    }
    this.stepDurationMinutes = stepDurationMinutes ?? this.stepDurationMinutes;
    this.breakDurationMinutes =
        breakDurationMinutes ?? this.breakDurationMinutes;
  }
}
