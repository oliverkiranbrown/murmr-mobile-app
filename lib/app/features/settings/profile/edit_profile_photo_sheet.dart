import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/auth_provider.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:matrix/matrix.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:image_picker/image_picker.dart';

Widget buildEditProfilePhotoSheet(BuildContext context, WidgetRef ref) {
  return shadcn.ShadcnUI(
    child: SizedBox(
      child: Container(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Edit Profile Picture').h4,
            SizedBox(height: 16,),
            shadcn.Button.text(
              onPressed: () async {
                // choose a photo
                final picker = ImagePicker();
                final XFile? image = 
                  await picker.pickImage(source: ImageSource.gallery);
                
                if (image == null) return;

                print(image.name);

                await ref
                  .read(UserProfilePhotoProvider.notifier)
                  .set(image);

                shadcn.closeSheet(context);
              },
              child: Text('Choose Photo'),
            ),
            SizedBox(height: 16,),
            shadcn.Button.text(
              onPressed: () async {
                // choose a photo
                final picker = ImagePicker();
                final XFile? image = 
                  await picker.pickImage(source: ImageSource.camera);
                
                if (image == null) return;

                print(image.name);

                await ref
                  .read(UserProfilePhotoProvider.notifier)
                  .set(image);

                shadcn.closeSheet(context);
                // Navigate back to profile screen
                GoRouter.of(context).go('/settings/profile_settings');
              },
              child: Text('Take Photo')
            )
          ],
        ),
      ),
    )
  );
}