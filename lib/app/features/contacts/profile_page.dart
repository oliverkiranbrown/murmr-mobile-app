import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hudl_mobile_app/providers/friendship_provider.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/utils/user_status.dart';
//import 'package:matrix/matrix_api_lite/generated/model.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'send_invite.dart';

class ProfilePage extends ConsumerWidget {
  final String userId;
  const ProfilePage({super.key, required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncProfile = ref.watch(profileProvider(userId));
    final asyncProfilePhoto = ref.watch(profilePhotoProvider(userId));
    final asyncRelationship = ref.watch(relationshipProvider(userId));

    return shadcn.ShadcnUI(
      child: (asyncProfile).when(
        data: (profile) {
          return Scaffold(
            appBar: AppBar(title: Text(profile.displayName ?? userId).h4),
            body: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  /// --- TOP THIRD ---
                  GestureDetector(
                    onTap: () {
                      GoRouter.of(
                        context,
                      ).go('/contacts/search/$userId/profile_photo_$userId');
                    },
                    child: asyncProfilePhoto.when(
                      data: (image) {
                        return shadcn.Avatar(
                          initials: profile.displayName?.isNotEmpty == true
                              ? profile.displayName![0].toUpperCase()
                              : userId.isNotEmpty ? userId[0].toUpperCase() : '?',
                          provider: image != null
                              ? MemoryImage(image.data)
                              : null,
                          size: 130,
                        );
                      },
                      error: (e, _) {
                        return Center(child: Text('Error: $e'));
                      },
                      loading: () => Center(child: CircularProgressIndicator()),
                    ),
                  ),
                  SizedBox(height: 16),

                  /// --- MIDDLE THIRD ---
                  Text(userId, style: TextStyle(fontSize: 16)).muted,
                  SizedBox(height: 16),

                  /// --- User Relationship ---
                  SizedBox(
                    width: double.infinity,

                    /// Async Block
                    child: asyncRelationship.when(
                      error: (e, _) => Center(child: Text("Error: $e")),
                      loading: () => CircularProgressIndicator(),
                      data: (relationship) {
                        print('The relationship for $userId is $relationship');

                        /// Discovered a new user and request them
                        if (relationship == FriendshipStatus.noRelationship) {
                          //if (relationship.canSendRequest) {
                          return shadcn.Button.primary(
                            /// TODO: Check logic here
                            // enabled: relationship == null,
                            onPressed:
                                relationship == FriendshipStatus.noRelationship
                                ? () {
                                    shadcn.openSheet(
                                      context: context,
                                      builder: (context) {
                                        return buildFriendInviteDrawer(
                                          context,
                                          ref,
                                          profile,
                                        );
                                      },
                                      position: shadcn.OverlayPosition.bottom,
                                    );
                                  }
                                : null,
                            child: Center(
                              child: Text(
                                /// No relationship between users so invite
                                'Add Friend',
                              ),
                            ),
                          );
                        }
                        /// Been invited to room by user
                        else if (relationship ==
                            FriendshipStatus.sentRequestAwaitingResponse) {
                          print('can cancel event bc invieted to room');
                          return shadcn.Button.secondary(
                            /// TODO: Check logic here
                            //enabled: relationship == null,
                            onPressed: () {
                              ref
                                  .read(relationshipProvider(userId).notifier)
                                  .cancelUserRequest();
                            },

                            /// TODO: package this up neatly so defined in one place
                            child: Center(child: Text('Cancel Request?')),
                          );
                        }
                        /// Recived friendship request, ready to accept
                        else if (relationship ==
                            FriendshipStatus.recievedRequestCanRespond) {
                          return shadcn.Button.primary(
                            /// TODO: Check logic here
                            //enabled: relationship == null,
                            onPressed: () {
                              ref
                                  .read(relationshipProvider(userId).notifier)
                                  .acceptRequest();
                            },
                            child: Center(child: Text('Accept Request?')),
                          );
                        }
                        /// Mates!
                        else if (relationship == FriendshipStatus.friends) {
                          return shadcn.Button.secondary(
                            onPressed: () async {
                              final confirmed = await shadcn.showDialog<bool>(
                                context: context,
                                builder: (ctx) => shadcn.AlertDialog(
                                  title: const Text('Remove friend'),
                                  content: Text(
                                    'Are you sure you want to unfriend '
                                    '${profile.displayName ?? userId}?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.of(ctx).pop(false),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.of(ctx).pop(true),
                                      child: const Text('Unfriend'),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmed == true) {
                                await ref
                                    .read(relationshipProvider(userId).notifier)
                                    .unfriend();
                              }
                            },
                            child: const Center(child: Text('Unfriend')),
                          );
                        }

                        /// TODO: implement the banning view

                        return Center(
                          child: Text('No user relationship computed'),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        error: (e, _) {
          print(e);
          return shadcn.Center(child: Text('Error: $e'));
        },
        loading: () => shadcn.CircularProgressIndicator(),
      ),
    );
  }
}
