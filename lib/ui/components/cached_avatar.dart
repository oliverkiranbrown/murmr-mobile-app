import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:matrix/matrix_api_lite/generated/fixed_model.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Renders a [shadcn.Avatar] from an [AsyncValue] produced by one of the
/// avatar-fetching providers in `matrix_providers.dart`, falling back to
/// [initials] while loading, on error, or when there is no image.
///
/// Uses `skipLoadingOnReload: true` so a background refetch never flashes a
/// spinner over an avatar that's already showing — the previous image (or
/// initials) stays put until new data is ready.
class CachedAvatar extends StatelessWidget {
  const CachedAvatar({
    super.key,
    required this.photo,
    required this.initials,
    this.size = 50,
  });

  final AsyncValue<FileResponse?> photo;
  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return photo.when(
      skipLoadingOnReload: true,
      data: (image) => shadcn.Avatar(
        initials: initials,
        provider: image != null ? MemoryImage(image.data) : null,
        size: size,
      ),
      error: (e, _) => shadcn.Avatar(initials: initials, size: size),
      loading: () => shadcn.Avatar(initials: initials, size: size),
    );
  }
}
