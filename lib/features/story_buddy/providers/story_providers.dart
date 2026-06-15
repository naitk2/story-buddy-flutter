import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:story_buddy/features/story_buddy/domain/entities/story.dart';
import 'package:story_buddy/features/story_buddy/domain/repositories/story_repository.dart';
import 'package:story_buddy/features/story_buddy/domain/usecases/fetch_stories_use_case.dart';

// ---------------------------------------------------------------------------
// Infrastructure providers
// ---------------------------------------------------------------------------

/// Provides the concrete [StoryRepository]. Swap the implementation here
/// to point at a mock for tests — no widget code changes needed.
final storyRepositoryProvider = Provider<StoryRepository>((ref) {
  // TODO: inject StoryRemoteDataSource (e.g. via ref.watch(httpClientProvider))
  throw UnimplementedError('Wire up StoryRemoteDataSource');
});

/// Provides the [FetchStoriesUseCase] bound to the real repository.
final fetchStoriesUseCaseProvider = Provider<FetchStoriesUseCase>((ref) {
  return FetchStoriesUseCase(ref.watch(storyRepositoryProvider));
});

// ---------------------------------------------------------------------------
// Child age — comes from your auth/profile feature in a real app.
// ---------------------------------------------------------------------------

final childAgeProvider = StateProvider<int>((ref) => 6);

// ---------------------------------------------------------------------------
// Async story list provider
// ---------------------------------------------------------------------------

/// Fetches age-appropriate stories. Rebuilds automatically when [childAge]
/// changes. Uses [AsyncNotifierProvider] for fine-grained loading / error UI.
final storyListProvider =
    AsyncNotifierProvider<StoryListNotifier, List<Story>>(
  StoryListNotifier.new,
);

class StoryListNotifier extends AsyncNotifier<List<Story>> {
  @override
  Future<List<Story>> build() async {
    final childAge = ref.watch(childAgeProvider);
    final useCase = ref.watch(fetchStoriesUseCaseProvider);
    return useCase(childAge: childAge);
  }

  /// Call this after a child completes a story to refresh the list.
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }
}

// ---------------------------------------------------------------------------
// Selected story provider (for detail / reader screen)
// ---------------------------------------------------------------------------

/// Holds the currently selected [Story.id]. Null when no story is open.
final selectedStoryIdProvider = StateProvider<String?>((ref) => null);

/// Derives the full [Story] object from [selectedStoryIdProvider].
final selectedStoryProvider = Provider<Story?>((ref) {
  final id = ref.watch(selectedStoryIdProvider);
  if (id == null) return null;
  return ref.watch(storyListProvider).valueOrNull?.firstWhere(
        (s) => s.id == id,
        orElse: () => throw StateError('Story $id not found in list'),
      );
});
