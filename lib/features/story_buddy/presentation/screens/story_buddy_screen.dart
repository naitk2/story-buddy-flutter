import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:story_buddy/features/story_buddy/domain/entities/story.dart';
import 'package:story_buddy/features/story_buddy/providers/story_providers.dart';
import 'package:story_buddy/features/story_buddy/presentation/widgets/story_card.dart';

/// Entry-point screen for the Story Buddy feature.
///
/// Uses [ConsumerWidget] (Riverpod) so it rebuilds only when [storyListProvider]
/// emits a new value. All heavy work is offloaded to the provider / use-case.
class StoryBuddyScreen extends ConsumerWidget {
  const StoryBuddyScreen({super.key});

  static const routeName = '/story-buddy';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storiesAsync = ref.watch(storyListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Story Buddy 📖')),
      body: storiesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Oops! $err')),
        data: (stories) => _StoriesGrid(stories: stories),
      ),
    );
  }
}

class _StoriesGrid extends StatelessWidget {
  const _StoriesGrid({required this.stories});

  final List<Story> stories;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.75,
      ),
      itemCount: stories.length,
      itemBuilder: (_, index) => StoryCard(story: stories[index]),
    );
  }
}
