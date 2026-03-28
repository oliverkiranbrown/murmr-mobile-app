import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart' show useFuture, useMemoized;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/app/features/home/event_form/confirm_event.dart';
import 'package:hudl_mobile_app/app/features/home/event_form/input_details.dart';
import 'package:hudl_mobile_app/app/features/home/event_form/invite_friends.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:hudl_mobile_app/utils/pixel_art_generator.dart';

/// The multi-step drawer for creating a new event, or editing an existing one.
///
/// When [editRoomId] is `null` the drawer operates in **create** mode:
/// the full three-step flow (details → invite → confirm/send) is available.
///
/// When [editRoomId] is provided the drawer operates in **edit** mode:
/// `InputEventDetails` saves changes to the existing room, and `InviteFriends`
/// invites new members to it. The confirmation step is not shown.
///
/// In **create** mode a pixel-art mosaic is generated in memory (using
/// [previewSeed]) and displayed as a blurred background behind all three steps.
/// The seed is supplied by the caller so it is always fresh — generated at the
/// moment the user taps "Create Event", not inside the widget where stale hook
/// state could be reused. The image is not uploaded until the event room is
/// created.
///
/// [editRoomId] — Matrix room ID of the event being edited, or `null` for
///   a new event.
/// [previewSeed] — integer seed for the in-memory preview image. Callers
///   should pass `DateTime.now().millisecondsSinceEpoch` at the time they open
///   the drawer. Ignored in edit mode.
class EventCreationDrawer extends HookConsumerWidget {
  /// Creates an [EventCreationDrawer].
  ///
  /// [editRoomId] — when non-null, the drawer edits the given event room
  ///   instead of creating a new one.
  /// [previewSeed] — seed for the pixel-art preview; pass a fresh timestamp
  ///   from the call site so a new image is shown on every open.
  const EventCreationDrawer({
    super.key,
    this.editRoomId,
    required this.previewSeed,
  });

  final String? editRoomId;
  final int previewSeed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(eventCreationPageProvider);

    // useMemoized with no deps runs exactly once per widget mount.
    // The seed comes from the constructor (set at call time) so it is always
    // different between drawer opens, regardless of hook lifecycle.
    final imageFuture = useMemoized(
      () => editRoomId == null
          ? generatePixelMosaic(seed: previewSeed)
          : Future<Uint8List?>.value(null),
    );
    final imageSnapshot = useFuture(imageFuture);
    final imageBytes = imageSnapshot.data;

    Widget pageWidget;
    switch (page) {
      case EventDrawerPage.inputDetails:
        pageWidget = InputEventDetails(editRoomId: editRoomId);
      case EventDrawerPage.inviteUsers:
        pageWidget = InviteFriends(editRoomId: editRoomId);
      case EventDrawerPage.confirmation:
        pageWidget = ConfirmEvent();
    }

    // In edit mode there is already a real room avatar, so skip the preview.
    if (editRoomId != null) return pageWidget;

    return Stack(
      fit: StackFit.expand,
      children: [
        // ── Pixel-art background ──────────────────────────────────────
        if (imageBytes != null)
          Image.memory(imageBytes, fit: BoxFit.cover)
        else
          // Gradient shown for the brief moment before the image is ready.
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFF6B35),
                  Color(0xFFFF8C42),
                  Color(0xFF2D1B69),
                ],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),

        // ── Blur + dark scrim ─────────────────────────────────────────
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(color: Colors.black.withValues(alpha: 0.45)),
        ),

        // ── Drawer content ────────────────────────────────────────────
        pageWidget,
      ],
    );
  }
}
