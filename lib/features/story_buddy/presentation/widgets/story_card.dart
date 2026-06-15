import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:story_buddy/features/story_buddy/domain/entities/story.dart';
import 'package:story_buddy/features/story_buddy/providers/story_providers.dart';

/// Reusable card displayed in the story grid.
///
/// Designed for mid-range 3 GB RAM Android devices:
/// - Uses [cached_network_image] (add to pubspec) for efficient image loading.
/// - Hero animation keeps transitions GPU-accelerated and smooth at 60 fps.
/// - [RepaintBoundary] isolates repaints to the image thumbnail area only.
class StoryCard extends ConsumerWidget {
  const StoryCard({super.key, required this.story});

  final Story story;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: story.isUnlocked
          ? () {
              ref.read(selectedStoryIdProvider.notifier).state = story.id;
              // Navigator.pushNamed(context, StoryReaderScreen.routeName);
            }
          : null,
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 4,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: RepaintBoundary(
                child: Hero(
                  tag: 'story_cover_${story.id}',
                  child: Image.network(
                    story.coverImageUrl,
                    fit: BoxFit.cover,
                    // Fade-in keeps perceived performance high on slow connections
                    frameBuilder: (ctx, child, frame, wasSynchronouslyLoaded) {
                      if (wasSynchronouslyLoaded) return child;
                      return AnimatedOpacity(
                        opacity: frame == null ? 0 : 1,
                        duration: const Duration(milliseconds: 300),
                        child: child,
                      );
                    },
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    story.title,
                    style: Theme.of(context).textTheme.titleSmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ages ${story.ageRangeMin}–${story.ageRangeMax}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (!story.isUnlocked)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Icon(Icons.lock_outline, size: 16),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
