
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/auth_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:matrix/matrix.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import './edit_profile_photo_sheet.dart';
import 'package:flutter/services.dart';

class ProfileSettingsScreen extends HookConsumerWidget {
  const ProfileSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    final displayname = 
      ref.watch(userDisplayNameProvider).requireValue 
      ?? 'No Name Set';

    final userId = ref.watch(userIdProvider) ?? '';

    final userProfilePhotoAsync = ref.watch(userProfilePhotoProvider);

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
                onTap: () async {
                  GoRouter.of(context).go('/settings/profile_settings/profile_picture');
                },
                child: Center(
                  child: userProfilePhotoAsync.when(
                    data: (photo) => shadcn.Avatar(
                      initials: displayname[0].toUpperCase(),
                      provider: photo != null
                        ? MemoryImage(photo.data)
                        : null,
                      size: 132,
                    ),
                    error: (e, _) { 
                      return shadcn.Avatar(
                        initials: displayname[0],
                        provider: null,
                        size: 128
                      );
                    },
                    loading: () => CircularProgressIndicator(),
                  )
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
              
              /// Display Name
              _inputPopup(
                label: 'Display name',
                data: displayname,
                context: context,
                ref: ref,
                sheet: _buildDisplayNameSheet(context, ref, displayname)
                //data: user.displayname ?? 'No Display Name'
              ),
              SizedBox(height: 32,),

              /// Username Display
              _inputPopup(
                label: 'Username',
                data: userId,
                context: context,
                ref: ref,
                sheet: null
                //data: user.displayname ?? 'No Display Name'
              ),
              SizedBox(height: 32,),

              /// Display Name
              _inputPopup(
                label: 'Phone number',
                data: displayname,
                context: context,
                ref: ref,
                sheet: _buildDisplayNameSheet(context, ref, displayname)
                //data: user.displayname ?? 'No Display Name'
              ),
              SizedBox(height: 32,),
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

  /// Sheet at the bottom of the settings screen to change display name
  Widget _buildDisplayNameSheet(
    BuildContext context,
    WidgetRef ref,
    String initialValue
  ) {
    final controller = TextEditingController(text: initialValue);
    /// Avoid a display name that will break screen
    const int maxDisplayNameLength = 15;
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
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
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
                    if (value.isEmpty || value.length > maxDisplayNameLength) return;

                    // Update state via riverpod notifier
                    await ref
                      .read(userDisplayNameProvider.notifier)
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
              inputFormatters: [
                LengthLimitingTextInputFormatter(maxDisplayNameLength)
              ],
            ),

            SizedBox(height: 32,),

            // --- Background text
            Padding(
              padding: EdgeInsetsGeometry.all(16),
              child: Text(
                'This is the name other users will see',
                style: TextStyle(
                  fontSize: 16
                ),
              ).muted,
            )
          ],
        ),
      )
    );
  }
}

