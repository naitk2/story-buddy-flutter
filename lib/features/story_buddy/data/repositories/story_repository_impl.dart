import 'package:story_buddy/features/story_buddy/data/models/story_model.dart';
import 'package:story_buddy/features/story_buddy/domain/entities/story.dart';
import 'package:story_buddy/features/story_buddy/domain/repositories/story_repository.dart';

/// Concrete implementation of [StoryRepository].
///
/// Inject a [StoryRemoteDataSource] (and optionally a local cache source)
/// via the constructor. Riverpod will manage the lifetime of this object.
class StoryRepositoryImpl implements StoryRepository {
  const StoryRepositoryImpl(this._remoteDataSource);

  final StoryRemoteDataSource _remoteDataSource;

  @override
  Future<List<Story>> fetchStories({required int childAge}) async {
    final models = await _remoteDataSource.getStories(childAge: childAge);
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<Story?> fetchStoryById(String id) async {
    final model = await _remoteDataSource.getStoryById(id);
    return model?.toEntity();
  }

  @override
  Future<void> markCompleted(String storyId) =>
      _remoteDataSource.markCompleted(storyId);
}

// ---------------------------------------------------------------------------
// Data-source contract (place in datasources/ for real projects)
// ---------------------------------------------------------------------------

abstract interface class StoryRemoteDataSource {
  Future<List<StoryModel>> getStories({required int childAge});
  Future<StoryModel?> getStoryById(String id);
  Future<void> markCompleted(String storyId);
}
