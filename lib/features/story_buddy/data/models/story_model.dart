import 'package:story_buddy/features/story_buddy/domain/entities/story.dart';

/// Data-layer DTO that maps directly to your API / local DB schema.
///
/// Use [StoryModel.fromJson] to parse network responses and [toEntity] to
/// convert to the clean domain [Story] type. This keeps serialisation
/// concerns entirely within the data layer.
class StoryModel {
  const StoryModel({
    required this.id,
    required this.title,
    required this.coverImageUrl,
    required this.ageRangeMin,
    required this.ageRangeMax,
    required this.durationSeconds,
    required this.isUnlocked,
  });

  final String id;
  final String title;
  final String coverImageUrl;
  final int ageRangeMin;
  final int ageRangeMax;
  final int durationSeconds;
  final bool isUnlocked;

  factory StoryModel.fromJson(Map<String, dynamic> json) => StoryModel(
        id: json['id'] as String,
        title: json['title'] as String,
        coverImageUrl: json['cover_image_url'] as String,
        ageRangeMin: json['age_range_min'] as int,
        ageRangeMax: json['age_range_max'] as int,
        durationSeconds: json['duration_seconds'] as int,
        isUnlocked: json['is_unlocked'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'cover_image_url': coverImageUrl,
        'age_range_min': ageRangeMin,
        'age_range_max': ageRangeMax,
        'duration_seconds': durationSeconds,
        'is_unlocked': isUnlocked,
      };

  /// Converts to the domain entity. Called at the repository boundary.
  Story toEntity() => Story(
        id: id,
        title: title,
        coverImageUrl: coverImageUrl,
        ageRangeMin: ageRangeMin,
        ageRangeMax: ageRangeMax,
        durationSeconds: durationSeconds,
        isUnlocked: isUnlocked,
      );
}
