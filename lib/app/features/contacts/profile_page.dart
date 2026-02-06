import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/utils/user_status.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'send_invite.dart';

class ProfilePage extends ConsumerWidget {
  final String userId;
  const ProfilePage({super.key, required this.userId});

  

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    final asyncProfile = ref.watch(profileProvider(userId));
    final asyncProfilePhoto = ref.watch(profilePhotoProvider(userId));
    /// Grab the provider to see your relationship to this user
    /// TODO: Add proper error handling to this 
    final asyncUserRelationship = ref.watch(userRelationshipProvider(userId));

    // TODO: implement build
    return shadcn.ShadcnUI(
      child: (asyncProfile).when(
        data: (profile) {
          return Scaffold(
            appBar: AppBar(
              title: Text(profile.displayName ?? userId).h4,
            ),
            body: asyncUserRelationship.when(
              data: (userRelationship) {
                return Padding(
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
                        child: shadcn.Button.primary(
                          /// TODO: Check logic here 
                          enabled: userRelationship == UserStatus.uncontacted,
                          /// TODO: make this button reactive to all 
                          /// possible values of [UserStatus]
                          child: Text(
                            userRelationship == UserStatus.uncontacted
                            ? 'Add Friend'
                            : 'Already mates!'
                          ),
                          onPressed: () {
                            shadcn.openSheet(
                              context: context, 
                              builder: (context) {
                                return buildFriendInviteDrawer(context, ref, profile);
                              }, 
                              position: shadcn.OverlayPosition.bottom
                            );
                          }, 
                        )
                      )
                    ],
                  ),
                );
              }, 
              error: (e, _) => Center(child: Text('Error: $e'),), 
              loading: () => Center(child: CircularProgressIndicator(),)
            )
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