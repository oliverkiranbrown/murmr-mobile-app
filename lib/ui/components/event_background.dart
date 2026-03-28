import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';

/// Full-bleed background widget for event screens.
///
/// Watches [roomAvatarProvider] for [roomId] and shows the pixel-art cover
/// image once loaded. Falls back to the warm sunset gradient while the image
/// is loading or if no avatar has been set yet.
///
/// Designed to sit behind a [BackdropFilter] blur layer:
/// ```dart
/// Stack(
///   fit: StackFit.expand,
///   children: [
///     EventBackground(roomId: roomId),
///     BackdropFilter(
///       filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
///       child: Container(color: Colors.black.withValues(alpha: 0.45)),
///     ),
///     // … content …
///   ],
/// )
/// ```
///
/// [roomId] — Matrix room ID whose avatar is used as the background image.
class EventBackground extends ConsumerWidget {
  /// Creates an [EventBackground] for the given [roomId].
  const EventBackground({super.key, required this.roomId});

  final String roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Use the full-resolution content so the background is crisp at any size.
    final avatarAsync = ref.watch(roomAvatarFullProvider(roomId));
    final imageBytes = avatarAsync.asData?.value?.data;

    if (imageBytes != null) {
      return Image.memory(imageBytes, fit: BoxFit.cover);
    }

    return const _SunsetGradient();
  }
}

/// Warm sunset gradient fallback shown while the event cover loads or when
/// no cover has been generated yet.
class _SunsetGradient extends StatelessWidget {
  const _SunsetGradient();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF6B35), Color(0xFFFF8C42), Color(0xFF2D1B69)],
          stops: [0.0, 0.5, 1.0],
        ),
      ),
    );
  }
}
