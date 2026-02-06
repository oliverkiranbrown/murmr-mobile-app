import 'package:flutter/material.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/utils/user_status.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:matrix/matrix_api_lite/generated/model.dart';

Widget buildFriendInviteDrawer(
  BuildContext context, 
  WidgetRef ref, 
  Profile profile
) {
  String userId = profile.userId;
  final asyncProfilePhoto = ref.watch(profilePhotoProvider(userId));
  final asyncUserRelationship = ref.watch(userRelationshipProvider(userId));

  return shadcn.ShadcnUI(
    child: SizedBox(
      child: Container(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            /// Profile Photo
            /// TODO: Implement DRY!!!!!
            SizedBox(height: 8,),
            asyncProfilePhoto.when(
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
              error: (e, _) => Center(child: Text('Error: $e')), 
              loading: () => Center(child: CircularProgressIndicator(),)
            ),
            SizedBox(height: 12,),

            /// Text explanation
            Text('Send Invite?').h4,
            SizedBox(height: 8,),
            Text(
              'Would you like to send a friend request to ${profile.displayName} ($userId)?', 
              textAlign: TextAlign.center,
            ).textMuted,
            SizedBox(height: 12,),

            /// Button to send request
            Padding(
              padding: EdgeInsetsGeometry.all(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                /// Column of buttons (send invite and cancel)
                children: [

                  asyncUserRelationship.when(
                    data: (userRelationship) {
                      return shadcn.Button.primary(
                        enabled: userRelationship == UserStatus.uncontacted,
                        child: Padding(
                          padding: EdgeInsetsGeometry.all(8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(shadcn.BootstrapIcons.personAdd),
                              SizedBox(width: 8,),
                              Text(
                                userRelationship == UserStatus.uncontacted 
                                ? 'Send Request'
                                : 'Cannot contact'
                              )
                            ],
                          )
                        ),
                        
                        /// -------------------------------
                        /// --- Send friendshup invite ----
                        /// -------------------------------
                        
                        onPressed: () async {
                          /// Send out room invite via provider
                          final userRelationship = await ref.read(userRelationshipProvider(userId).future);

                          if (userRelationship == UserStatus.uncontacted) {
                            ref
                              .read(userRelationshipProvider(userId).notifier)
                              .sendRequest();

                            print('message sent');
                            final newRel = await ref.watch(userRelationshipProvider(userId).future);
                            print('Updated user rel is $newRel');
                          }

                          print(userRelationship);
                          
                        },
                      );
                    }, 
                    error: (e, _) => Center(child: Text('Error: $e')), 
                    loading: () => Center(child: CircularProgressIndicator(),)
                  ),
                  /// Send
                  
                  SizedBox(height: 8,),

                  /// Cancel
                  shadcn.Button.text(
                    child: Text('Cancel'),
                    onPressed: () => shadcn.closeSheet(context),
                  )
                ],
              )
            )
          ],
        ),
      ),
    )
  );
}