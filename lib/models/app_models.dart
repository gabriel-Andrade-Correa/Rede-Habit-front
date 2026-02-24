class UserModel {
  final String id;
  final String name;
  final String email;
  final String? avatarUrl;
  final int xp;
  final int level;
  final int currentStreak;
  final int totalHabitsCompleted;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.avatarUrl,
    required this.xp,
    required this.level,
    required this.currentStreak,
    required this.totalHabitsCompleted,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      avatarUrl: json['avatarUrl'] as String?,
      xp: json['xp'] as int? ?? 0,
      level: json['level'] as int? ?? 1,
      currentStreak: json['currentStreak'] as int? ?? 0,
      totalHabitsCompleted: json['totalHabitsCompleted'] as int? ?? 0,
    );
  }
}

class HabitModel {
  final String id;
  final String title;
  final String frequency;
  final String? kind;
  final double? targetValue;
  final String? unit;
  final int streak;
  final int totalCompletions;
  final String? lastCompletedDate;

  HabitModel({
    required this.id,
    required this.title,
    required this.frequency,
    required this.kind,
    required this.targetValue,
    required this.unit,
    required this.streak,
    required this.totalCompletions,
    required this.lastCompletedDate,
  });

  factory HabitModel.fromJson(Map<String, dynamic> json) {
    return HabitModel(
      id: json['id'] as String,
      title: json['title'] as String,
      frequency: json['frequency'] as String? ?? 'daily',
      kind: json['kind'] as String?,
      targetValue: (json['targetValue'] as num?)?.toDouble(),
      unit: json['unit'] as String?,
      streak: json['streak'] as int? ?? 0,
      totalCompletions: json['totalCompletions'] as int? ?? 0,
      lastCompletedDate: json['lastCompletedDate'] as String?,
    );
  }
}

class FeedEventModel {
  final String id;
  final String? userId;
  final String type;
  final String message;
  final String createdAt;
  final int likesCount;
  final bool likedByMe;
  final String userName;
  final String? userAvatarUrl;
  final String? proofImageUrl;
  final String? mood;
  final int? energy;

  FeedEventModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.message,
    required this.createdAt,
    required this.likesCount,
    required this.likedByMe,
    required this.userName,
    required this.userAvatarUrl,
    required this.proofImageUrl,
    required this.mood,
    required this.energy,
  });

  factory FeedEventModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    final metadata = json['metadata'] as Map<String, dynamic>?;

    return FeedEventModel(
      id: json['id'] as String,
      userId: json['userId']?.toString(),
      type: json['type'] as String? ?? 'event',
      message: json['message'] as String? ?? '',
      createdAt: json['createdAt'] as String? ?? '',
      likesCount: json['likesCount'] as int? ?? 0,
      likedByMe: json['likedByMe'] as bool? ?? false,
      userName: (user?['name'] as String?) ?? 'Usuario',
      userAvatarUrl: (user?['avatarUrl'] as String?) ?? (json['avatarUrl'] as String?),
      proofImageUrl: json['proofImageUrl'] as String?,
      mood: metadata?['mood'] as String?,
      energy: (metadata?['energy'] as num?)?.toInt(),
    );
  }

  FeedEventModel copyWith({
    String? id,
    String? userId,
    String? type,
    String? message,
    String? createdAt,
    int? likesCount,
    bool? likedByMe,
    String? userName,
    String? userAvatarUrl,
    String? proofImageUrl,
    String? mood,
    int? energy,
  }) {
    return FeedEventModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      message: message ?? this.message,
      createdAt: createdAt ?? this.createdAt,
      likesCount: likesCount ?? this.likesCount,
      likedByMe: likedByMe ?? this.likedByMe,
      userName: userName ?? this.userName,
      userAvatarUrl: userAvatarUrl ?? this.userAvatarUrl,
      proofImageUrl: proofImageUrl ?? this.proofImageUrl,
      mood: mood ?? this.mood,
      energy: energy ?? this.energy,
    );
  }
}

class ProfileStatsModel {
  final int habitsCount;
  final int weeklyCompletions;
  final int weeklyGoalTarget;
  final double weeklyGoalProgress;
  final int lastWeekCompletions;
  final int weekDelta;
  final int? reminderHour;
  final List<AchievementModel> achievements;
  final List<ChallengeEntryModel> challengeTop;

  ProfileStatsModel({
    required this.habitsCount,
    required this.weeklyCompletions,
    required this.weeklyGoalTarget,
    required this.weeklyGoalProgress,
    required this.lastWeekCompletions,
    required this.weekDelta,
    required this.reminderHour,
    required this.achievements,
    required this.challengeTop,
  });

  factory ProfileStatsModel.fromJson(Map<String, dynamic> json) {
    final achievementsRaw = json['achievements'] as List<dynamic>? ?? [];
    final challengeRaw = json['challengeTop'] as List<dynamic>? ?? [];
    return ProfileStatsModel(
      habitsCount: json['habitsCount'] as int? ?? 0,
      weeklyCompletions: json['weeklyCompletions'] as int? ?? 0,
      weeklyGoalTarget: (json['weeklyGoalTarget'] as num?)?.toInt() ?? 0,
      weeklyGoalProgress: (json['weeklyGoalProgress'] as num?)?.toDouble() ?? 0,
      lastWeekCompletions: (json['lastWeekCompletions'] as num?)?.toInt() ?? 0,
      weekDelta: (json['weekDelta'] as num?)?.toInt() ?? 0,
      reminderHour: (json['reminderHour'] as num?)?.toInt(),
      achievements: achievementsRaw
          .map((item) => AchievementModel.fromJson(item as Map<String, dynamic>))
          .toList(),
      challengeTop: challengeRaw
          .map((item) => ChallengeEntryModel.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class AchievementModel {
  final String id;
  final String label;
  final bool unlocked;

  AchievementModel({
    required this.id,
    required this.label,
    required this.unlocked,
  });

  factory AchievementModel.fromJson(Map<String, dynamic> json) {
    return AchievementModel(
      id: json['id'] as String? ?? '',
      label: json['label'] as String? ?? '',
      unlocked: json['unlocked'] as bool? ?? false,
    );
  }
}

class ChallengeEntryModel {
  final int rank;
  final String userId;
  final String userName;
  final String? avatarUrl;
  final int completions;

  ChallengeEntryModel({
    required this.rank,
    required this.userId,
    required this.userName,
    required this.avatarUrl,
    required this.completions,
  });

  factory ChallengeEntryModel.fromJson(Map<String, dynamic> json) {
    return ChallengeEntryModel(
      rank: json['rank'] as int? ?? 0,
      userId: json['userId'] as String? ?? '',
      userName: json['userName'] as String? ?? 'Usuario',
      avatarUrl: json['avatarUrl'] as String?,
      completions: json['completions'] as int? ?? 0,
    );
  }
}

class JourneyEntryModel {
  final String id;
  final String date;
  final String createdAt;
  final String message;
  final String habitTitle;
  final String? mood;
  final int? energy;
  final String? proofImageUrl;

  JourneyEntryModel({
    required this.id,
    required this.date,
    required this.createdAt,
    required this.message,
    required this.habitTitle,
    required this.mood,
    required this.energy,
    required this.proofImageUrl,
  });

  factory JourneyEntryModel.fromJson(Map<String, dynamic> json) {
    return JourneyEntryModel(
      id: json['id'] as String? ?? '',
      date: json['date'] as String? ?? '',
      createdAt: json['createdAt'] as String? ?? '',
      message: json['message'] as String? ?? '',
      habitTitle: json['habitTitle'] as String? ?? 'Habito',
      mood: json['mood'] as String?,
      energy: (json['energy'] as num?)?.toInt(),
      proofImageUrl: json['proofImageUrl'] as String?,
    );
  }
}

class MissionModel {
  final String id;
  final String title;
  final String description;
  final int progress;
  final int target;
  final bool completed;

  MissionModel({
    required this.id,
    required this.title,
    required this.description,
    required this.progress,
    required this.target,
    required this.completed,
  });

  factory MissionModel.fromJson(Map<String, dynamic> json) {
    return MissionModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      progress: (json['progress'] as num?)?.toInt() ?? 0,
      target: (json['target'] as num?)?.toInt() ?? 0,
      completed: json['completed'] as bool? ?? false,
    );
  }
}

class Plan30Model {
  final int cycleNumber;
  final int cycleDay;
  final int target;
  final int completionsInCycle;
  final double progress;
  final String startDate;
  final String endDate;
  final List<PlanCheckpointModel> checkpoints;

  Plan30Model({
    required this.cycleNumber,
    required this.cycleDay,
    required this.target,
    required this.completionsInCycle,
    required this.progress,
    required this.startDate,
    required this.endDate,
    required this.checkpoints,
  });

  factory Plan30Model.fromJson(Map<String, dynamic> json) {
    final raw = json['checkpoints'] as List<dynamic>? ?? [];
    return Plan30Model(
      cycleNumber: (json['cycleNumber'] as num?)?.toInt() ?? 1,
      cycleDay: (json['cycleDay'] as num?)?.toInt() ?? 1,
      target: (json['target'] as num?)?.toInt() ?? 0,
      completionsInCycle: (json['completionsInCycle'] as num?)?.toInt() ?? 0,
      progress: (json['progress'] as num?)?.toDouble() ?? 0,
      startDate: json['startDate'] as String? ?? '',
      endDate: json['endDate'] as String? ?? '',
      checkpoints: raw
          .map((item) => PlanCheckpointModel.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PlanCheckpointModel {
  final int week;
  final int completions;

  PlanCheckpointModel({
    required this.week,
    required this.completions,
  });

  factory PlanCheckpointModel.fromJson(Map<String, dynamic> json) {
    return PlanCheckpointModel(
      week: (json['week'] as num?)?.toInt() ?? 0,
      completions: (json['completions'] as num?)?.toInt() ?? 0,
    );
  }
}

class DuelCandidateModel {
  final String userId;
  final String userName;
  final String? avatarUrl;

  DuelCandidateModel({
    required this.userId,
    required this.userName,
    required this.avatarUrl,
  });

  factory DuelCandidateModel.fromJson(Map<String, dynamic> json) {
    return DuelCandidateModel(
      userId: json['userId'] as String? ?? '',
      userName: json['userName'] as String? ?? 'Usuario',
      avatarUrl: json['avatarUrl'] as String?,
    );
  }
}

class WeeklyDuelModel {
  final String weekStart;
  final int daysLeft;
  final String leader;
  final DuelParticipantModel me;
  final DuelParticipantModel opponent;

  WeeklyDuelModel({
    required this.weekStart,
    required this.daysLeft,
    required this.leader,
    required this.me,
    required this.opponent,
  });

  factory WeeklyDuelModel.fromJson(Map<String, dynamic> json) {
    return WeeklyDuelModel(
      weekStart: json['weekStart'] as String? ?? '',
      daysLeft: (json['daysLeft'] as num?)?.toInt() ?? 0,
      leader: json['leader'] as String? ?? 'tie',
      me: DuelParticipantModel.fromJson(json['me'] as Map<String, dynamic>? ?? {}),
      opponent: DuelParticipantModel.fromJson(
        json['opponent'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

class DuelParticipantModel {
  final String userId;
  final String userName;
  final String? avatarUrl;
  final int completions;

  DuelParticipantModel({
    required this.userId,
    required this.userName,
    required this.avatarUrl,
    required this.completions,
  });

  factory DuelParticipantModel.fromJson(Map<String, dynamic> json) {
    return DuelParticipantModel(
      userId: json['userId'] as String? ?? '',
      userName: json['userName'] as String? ?? 'Usuario',
      avatarUrl: json['avatarUrl'] as String?,
      completions: (json['completions'] as num?)?.toInt() ?? 0,
    );
  }
}
