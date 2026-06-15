/// Represents a single story available in the Story Buddy feature.
///
/// This is a pure domain entity — it must NOT depend on any framework,
/// package, or data-layer concern. Keep it serialisation-free.
class Story {
  const Story({
    required this.id,
    required this.title,
    required this.coverImageUrl,
    required this.ageRangeMin,
    required this.ageRangeMax,
    required this.durationSeconds,
    this.isUnlocked = false,
  });

  final String id;
  final String title;
  final String coverImageUrl;
  final int ageRangeMin;
  final int ageRangeMax;

  /// Approximate audio/read-aloud duration in seconds.
  final int durationSeconds;

  /// Whether the child has access to this story.
  final bool isUnlocked;

  Story copyWith({
    String? id,
    String? title,
    String? coverImageUrl,
    int? ageRangeMin,
    int? ageRangeMax,
    int? durationSeconds,
    bool? isUnlocked,
  }) {
    return Story(
      id: id ?? this.id,
      title: title ?? this.title,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      ageRangeMin: ageRangeMin ?? this.ageRangeMin,
      ageRangeMax: ageRangeMax ?? this.ageRangeMax,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      isUnlocked: isUnlocked ?? this.isUnlocked,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Story && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
