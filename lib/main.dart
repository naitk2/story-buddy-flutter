import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:story_buddy/features/story_buddy/presentation/screens/story_narration_screen.dart';

void main() {
  runApp(
    // ProviderScope is the root of the Riverpod dependency graph.
    // All providers are scoped here — autoDispose cleans them up on route pop.
    const ProviderScope(
      child: StoryBuddyApp(),
    ),
  );
}

class StoryBuddyApp extends StatelessWidget {
  const StoryBuddyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Story Buddy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4ECDC4),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      // Start directly on the narration screen for now.
      // Replace with a proper router (go_router) when adding more features.
      home: const StoryNarrationScreen(),
      routes: {
        StoryNarrationScreen.routeName: (_) => const StoryNarrationScreen(),
      },
    );
  }
}
