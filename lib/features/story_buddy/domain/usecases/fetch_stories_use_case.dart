import 'package:story_buddy/features/story_buddy/domain/entities/story.dart';
import 'package:story_buddy/features/story_buddy/domain/repositories/story_repository.dart';

/// Use-case: retrieve all age-appropriate stories for the logged-in child.
///
/// Keeping business logic here (not in a provider or widget) ensures it is
/// independently testable and swappable without touching UI code.
class FetchStoriesUseCase {
  const FetchStoriesUseCase(this._repository);

  final StoryRepository _repository;

  Future<List<Story>> call({required int childAge}) =>
      _repository.fetchStories(childAge: childAge);
}
