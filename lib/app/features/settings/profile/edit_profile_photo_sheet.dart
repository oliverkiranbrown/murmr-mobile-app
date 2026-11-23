import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

Widget buildEditProfilePhotoSheet(BuildContext context, WidgetRef ref) {
  return shadcn.ShadcnUI(
    child: SizedBox(
      child: Container(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Edit Profile Picture').h4,
            SizedBox(height: 16),
            shadcn.Button.text(
              onPressed: () async {
                // choose a photo
                final picker = ImagePicker();
                final XFile? image = await picker.pickImage(
                  source: ImageSource.gallery,
                );

                if (image == null) return;

                await ref.read(userProfilePhotoProvider.notifier).set(image);

                if (!context.mounted) return;
                await shadcn.closeSheet(context);
              },
              child: Text('Choose Photo'),
            ),
            SizedBox(height: 16),
            shadcn.Button.text(
              onPressed: () async {
                // choose a photo
                final picker = ImagePicker();
                final XFile? image = await picker.pickImage(
                  source: ImageSource.camera,
                );

                if (image == null) return;

                await ref.read(userProfilePhotoProvider.notifier).set(image);

                if (!context.mounted) return;
                final router = GoRouter.of(context);
                await shadcn.closeSheet(context);
                // Navigate back to profile screen
                router.go('/settings/profile_settings');
              },
              child: Text('Take Photo'),
            ),
          ],
        ),
      ),
    ),
  );
}
