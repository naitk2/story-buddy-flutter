import 'package:story_buddy/features/story_buddy/domain/entities/story.dart';

/// Contract that the data layer must satisfy.
/// The domain layer only ever depends on this abstract class — never the impl.
abstract interface class StoryRepository {
  /// Returns all stories available for the given child's age.
  Future<List<Story>> fetchStories({required int childAge});

  /// Returns a single story by its unique [id].
  Future<Story?> fetchStoryById(String id);

  /// Marks a story as completed for progress tracking.
  Future<void> markCompleted(String storyId);
}
