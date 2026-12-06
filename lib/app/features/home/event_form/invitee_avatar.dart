import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/mxc_to_http.dart';

/// A circular avatar showing the profile photo or a monogram fallback.
///
/// Converts the `mxc://` avatar URI to raw bytes via the Matrix client before
/// rendering, since Flutter's image loaders only accept `http(s)://` URLs.
class InviteeAvatar extends HookConsumerWidget {
  /// Creates an [InviteeAvatar].
  ///
  /// [profile] — the profile whose avatar or initials are displayed.
  const InviteeAvatar({super.key, required this.profile});

  final MurmrProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avatarUrl = profile.avatarUrl;

    final imageFuture = useMemoized(() async {
      if (avatarUrl == null) return null;
      final matrix = await ref.read(matrixServiceProvider.future);
      final [serverName, mediaId] = mxcToHttp(avatarUrl.toString());
      return matrix.client.getContent(serverName, mediaId);
    }, [avatarUrl]);

    final imageSnapshot = useFuture(imageFuture);

    if (imageSnapshot.hasData && imageSnapshot.data != null) {
      return CircleAvatar(
        radius: 22,
        backgroundImage: MemoryImage(imageSnapshot.data!.data),
      );
    }

    return CircleAvatar(
      radius: 22,
      backgroundColor: const Color(0xFFE48A1B).withValues(alpha: 0.15),
      child: Text(
        profile.displayName.isNotEmpty
            ? profile.displayName[0].toUpperCase()
            : '?',
        style: const TextStyle(
          color: Color(0xFFE48A1B),
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    );
  }
}
