import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Circular group avatar with a camera badge; tapping opens the gallery.
///
/// [initials] — fallback shown when there is no image.
/// [avatarProvider] — locally picked, server-fetched, or null.
/// [onPicked] — called with the chosen image, if the user picks one.
class GroupAvatarPicker extends StatelessWidget {
  const GroupAvatarPicker({
    super.key,
    required this.initials,
    required this.avatarProvider,
    required this.onPicked,
  });

  final String initials;
  final ImageProvider? avatarProvider;
  final ValueChanged<XFile> onPicked;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: () async {
          final picker = ImagePicker();
          final image = await picker.pickImage(source: ImageSource.gallery);
          if (image != null) onPicked(image);
        },
        child: Stack(
          alignment: Alignment.bottomRight,
          children: [
            shadcn.Avatar(
              initials: initials,
              provider: avatarProvider,
              size: 80,
            ),
            Container(
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(4),
              child: const Icon(
                Icons.camera_alt,
                color: Colors.white,
                size: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
