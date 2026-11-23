import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

class ProfilePicturePage extends HookConsumerWidget {
  final String userId;

  const ProfilePicturePage({super.key, required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncProfilePhoto = ref.watch(profilePhotoProvider(userId));
    final asyncProfile = ref.watch(profileProvider(userId));

    return asyncProfile.when(
      skipLoadingOnReload: true,
      data: (profile) {
        return Scaffold(
          appBar: AppBar(title: shadcn.Text(profile.displayName ?? userId).h4),
          body: shadcn.ShadcnUI(
            child: asyncProfilePhoto.when(
              skipLoadingOnReload: true,
              data: (image) {
                return Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: image != null
                        // Profile photo to display
                        ? Image(
                            image: MemoryImage(image.data),
                            fit: BoxFit.cover,
                          )
                        // no profile photo to display
                        : Container(
                            width: double.infinity,
                            //color: Theme.of(context).colorScheme.inversePrimary,
                            color: Colors.grey.shade200,
                            alignment: Alignment.center,
                            child: Text(
                              profile.displayName != null
                                  ? profile.displayName!
                                  : userId,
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
      },
      error: (e, _) => Center(child: Text('Error: $e')),
      loading: () => Center(child: CircularProgressIndicator()),
    );
  }
}
