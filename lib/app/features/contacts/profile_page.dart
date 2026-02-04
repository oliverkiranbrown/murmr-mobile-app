import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

class ProfilePage extends ConsumerWidget {
  final String userId;

  const ProfilePage({super.key, required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncProfile = ref.watch(profileProvider(userId));
    final asyncProfilePhoto = ref.watch(profilePhotoProvider(userId));

    // TODO: implement build
    return shadcn.ShadcnUI(
      child: (asyncProfile).when(
        data: (profile) {
          return Scaffold(
            appBar: AppBar(
              title: Text(profile.displayName ?? userId).h4,
            ),
            body: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () {
                      GoRouter.of(context).go('/contacts/search/$userId/profile_photo_$userId');
                    },
                    child: asyncProfilePhoto.when(
                      data: (image) {
                        return shadcn.Avatar(
                          initials: profile.displayName != null 
                            ? profile.displayName![0].toUpperCase()
                            : userId[0].toUpperCase(),
                          provider: image != null 
                            ? MemoryImage(image.data)
                            : null,
                          size: 130,
                        );
                      }, 
                      error: (e, _) {
                        return Center(child: Text('Error: $e'));
                      }, 
                      loading: () => Center(child: CircularProgressIndicator(),)
                    ),
                  ),
                  SizedBox(height: 16,),
                  Text(
                    userId,
                    //style: Theme.of(context).textTheme.bodyMedium,
                    style: TextStyle(
                      fontSize: 16
                    ),
                  ).muted,
                  SizedBox(height: 16,),
                  SizedBox(
                    width: double.infinity,
                    child: shadcn.Button.outline(
                      child: Text('Add Friend'), 
                    )
                  )
                ],
              ),
            ),
          );
        }, 
        error: (e, _) {
          print(e);
          return shadcn.Center(child: Text('Error: $e'),);
        } , 
        loading: () => shadcn.CircularProgressIndicator()
      )
    );
  }
}