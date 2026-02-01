
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/app/features/auth/auth_provider.dart';
//import 'package:hudl_mobile_app/app/features/home/home_screen.dart';
import 'package:hudl_mobile_app/matrix/matrix_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import './edit_profile_photo_sheet.dart';

class ProfileSettingsScreen extends HookConsumerWidget {
  const ProfileSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // TODO: implement build
    //final userProfile = ref.watch(userProfileProvider);
    final displayname = 
      ref.watch(userDisplayNameProvider).requireValue 
      ?? 'No Name Set';

    final userId = ref.watch(userIdProvider) ?? '';

    return Scaffold(
      appBar: AppBar(
        title: shadcn.Text('Profile').h4,
      ),
      body: shadcn.ShadcnUI(
        child: Padding(
          padding: EdgeInsetsGeometry.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () {
                  // Enable a full sized view of profile photo
                  print('enable view of profile photo');
                },
                child: Center(
                  child: shadcn.Avatar(
                    initials: 'N/A',
                    provider: const NetworkImage(
                      'https://avatars.githubusercontent.com/u/64018564?v=4',
                    ),
                    size: 128,
                  ),
                )
              ),
              GestureDetector(
                onTap: () {
                  // Popup to edit profile pic
                  shadcn.openSheet(
                    context: context, 
                    builder: (context) {
                      // Build the bottom sheet for editing profile photo
                      return buildEditProfilePhotoSheet(context, ref);
                    }, 
                    position: shadcn.OverlayPosition.bottom
                  );
                },
                child: shadcn.Button.text(child: Text('Edit')),
              ),
              SizedBox(height: 32,),
              //Text(user.displayname ?? 'No Display Name').h4
              _inputPopup(
                label: 'Username',
                data: displayname,
                context: context,
                ref: ref,
                sheet: _buildDisplayNameSheet(context, ref, displayname)
                //data: user.displayname ?? 'No Display Name'
              ),
              SizedBox(height: 32,),
              //Text(user.displayname ?? 'No Display Name').h4
              _inputPopup(
                label: 'Username',
                data: userId,
                context: context,
                ref: ref,
                sheet: null
                //data: user.displayname ?? 'No Display Name'
              )
            ],
          ),
        )
      )
    );
  }

  Widget _inputPopup({
    required String label, 
    required String data,
    required BuildContext context,
    required WidgetRef ref,
    required Widget? sheet
  }) {
    return shadcn.ShadcnUI(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(width: 16,),
              Text(
                label,
                style: TextStyle(
                  color: Colors.grey
                ),
              ).bold.small,
            ],
          ),
          SizedBox(height: 8,),
          
          // card button
          shadcn.Button(
            style: shadcn.ButtonVariance.card,
            onPressed: () {
              // open dialogue sheeet
              if (sheet == null) return;
              shadcn.openSheet(
                context: context, 
                builder: (context) => sheet,
                position: shadcn.OverlayPosition.bottom
              );
            },
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    data,
                    overflow: TextOverflow.ellipsis,
                  )
                ),

                // Right Arrow
                shadcn.Icon(
                  Icons.chevron_right,
                  size: 20,
                )
              ],
            ), 
          )
        ],
      )
    );
  }


  Widget _buildDisplayNameSheet(
    BuildContext context,
    WidgetRef ref,
    String initialValue
  ) {
    final controller = TextEditingController(text: initialValue);

    
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsetsGeometry.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Top bar ---
            Row(
              children: [
                shadcn.Button.text(
                  onPressed: () => shadcn.closeSheet(context),
                  child: Text('Cancel')
                ),
                Spacer(),
                Text('Name').h4,
                Spacer(),
                shadcn.Button.text(
                  onPressed: () async {
                    // logic for updating state based on controller value
                    final value = controller.text.trim();
                    if (value.isEmpty) return;

                    // Update state via riverpod notifier
                    await ref.
                      read(userDisplayNameProvider.notifier)
                      .set(value);

                    shadcn.closeSheet(context);
                  },
                  /// TODO: change faded out or not based on if values diff
                  child: Text('Save')
                )
              ],
            ),

            SizedBox(height: 32,),

            // --- Input ---
            shadcn.TextField(
              controller: controller,
              placeholder: Text('Enter your display name'),
            ),

            SizedBox(height: 32,),

            // --- Background text
            Text(
              'This is the name that will see'
            ).muted
          ],
        ),
      )
    );
  }
  
}

