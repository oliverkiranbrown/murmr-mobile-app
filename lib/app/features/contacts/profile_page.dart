import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/utils/user_status.dart';
import 'package:matrix/matrix_api_lite/generated/model.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'send_invite.dart';

class ProfilePage extends ConsumerWidget {
  final String userId;
  const ProfilePage({super.key, required this.userId});  

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    // /// grab the latest copy of matrix state from stream
    // ref.watch(matrixSyncProvider);

    final asyncProfile = ref.watch(profileProvider(userId));
    final asyncProfilePhoto = ref.watch(profilePhotoProvider(userId));
    /// Grab the provider to see your relationship to this user
    /// TODO: Add proper error handling to this 
    final asyncRelationship = ref.watch(userRelationshipProvider(userId));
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
                    style: TextStyle(
                      fontSize: 16
                    ),
                  ).muted,
                  SizedBox(height: 16,),
                  SizedBox(
                    width: double.infinity,
                    child: asyncRelationship.when(
                      error: (e, _) => Center(child: Text("Error: $e"),), 
                      loading: () => CircularProgressIndicator(),
                      data: (relationship) {

                        print('The relationship for ${userId} is ${relationship}');

                        /// Discovered a new user and request them
                        if (relationship.canSendRequest) {
                          return shadcn.Button.primary(
                            /// TODO: Check logic here 
                            // enabled: relationship == null,
                            onPressed: relationship.canSendRequest
                              ? () {
                                shadcn.openSheet(
                                  context: context, 
                                  builder: (context) {
                                    return buildFriendInviteDrawer(context, ref, profile);
                                  }, 
                                  position: shadcn.OverlayPosition.bottom
                                );
                              }
                            : null,
                            child: Center(
                              child: Text(
                                relationship.label
                              ),
                            ),
                          );
                        }

                        //
                        else if (relationship == Membership.invite) {
                          print('can cancel event bc invieted to room');
                          return shadcn.Button.secondary(
                            /// TODO: Check logic here 
                            //enabled: relationship == null,
                            onPressed: () {
                              ref
                                .read(outgoingRequestsProvider.notifier)
                                .cancelUserRequest(userId);
                            },
                            child: Center(
                              child: Text(
                                relationship.label
                              ),
                            ),
                          );
                        }

                        else if (relationship == Membership.join) {
                          return shadcn.Button.secondary(
                            /// TODO: Check logic here 
                            //enabled: relationship == null,
                            onPressed: () {
                              /// TODO: Implement a revoke friendship tool
                            },
                            child: Center(
                              child: Text(
                                relationship.label
                              ),
                            )
                          );
                        }

                        return Center(child: Text('No user relationship computed'));


                      }
                    )
                  )
                ],
              ),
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