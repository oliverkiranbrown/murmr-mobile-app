import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/settings/profile/edit_profile_photo_sheet.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/providers/auth_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

class ProfilePictureScreen extends HookConsumerWidget {
  const ProfilePictureScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncPhoto = ref.watch(userProfilePhotoProvider);
    // Get either a display name or username
    final displayName = ref.watch(userDisplayNameProvider).requireValue;

    final userId = ref.watch(userIdProvider);

    // Get a single character to display
    final nameForInital = displayName?.trim().isNotEmpty == true
        ? displayName!
        : userId ?? '?';

    return Scaffold(
      appBar: AppBar(
        title: shadcn.Text('Profile Photo').h4,
        actions: [
          shadcn.IconButton.text(
            icon: Icon(shadcn.RadixIcons.pencil1),
            onPressed: () {
              shadcn.openSheet(
                context: context,
                builder: (context) {
                  return buildEditProfilePhotoSheet(context, ref);
                },
                position: shadcn.OverlayPosition.bottom,
              );
            },
          ),
        ],
      ),
      body: shadcn.ShadcnUI(
        child: asyncPhoto.when(
          skipLoadingOnReload: true,
          data: (image) {
            return Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: image != null
                    // Profile photo to display
                    ? Image(image: MemoryImage(image.data), fit: BoxFit.cover)
                    // no profile photo to display
                    : Container(
                        width: double.infinity,
                        //color: Theme.of(context).colorScheme.inversePrimary,
                        color: Colors.grey.shade200,
                        alignment: Alignment.center,
                        child: Text(
                          nameForInital[0].toUpperCase(),
                          style: Theme.of(context).textTheme.displayLarge,
                        ),
                      ),
              ),
            );
          },
          error: (e, _) => Center(child: Text('Error $e')),
          loading: () => CircularProgressIndicator(),
        ),
      ),
    );
  }
}
