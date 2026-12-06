import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/models/friend_group.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/ui/cached_avatar.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// A list tile representing a single contact [MurmrProfile].
///
/// Shows the contact avatar, name, Matrix ID or phone number, and a
/// trailing menu button that opens [_showContactMenu].
class ContactTile extends ConsumerWidget {
  final MurmrProfile profile;
  final VoidCallback onTap;
  final VoidCallback onMenuTap;

  const ContactTile({
    super.key,
    required this.profile,
    required this.onTap,
    required this.onMenuTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncProfilePhoto = ref.watch(
      profileThumbnailProvider(profile.matrixUserId),
    );

    return ListTile(
      leading: CachedAvatar(
        photo: asyncProfilePhoto,
        initials: profile.displayName.isNotEmpty
            ? profile.displayName[0].toUpperCase()
            : '?',
        size: 50,
      ),
      title: Text(profile.displayName),
      subtitle: Text(profile.matrixUserId ?? profile.phoneNumber ?? '').mono,
      trailing: IconButton(
        icon: const Icon(Icons.more_vert, size: 20),
        onPressed: onMenuTap,
      ),
      onTap: onTap,
    );
  }
}

/// A list tile representing a single [FriendGroup].
///
/// Shows the group avatar (initials fallback), name, and member count.
/// [onTap] opens the group options menu; [onLongPress] triggers the delete flow.
class GroupTile extends ConsumerWidget {
  final FriendGroup group;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const GroupTile({
    super.key,
    required this.group,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memberCount = group.members.length;
    final subtitle = memberCount == 1 ? '1 member' : '$memberCount members';
    final asyncAvatar = ref.watch(roomAvatarProvider(group.roomId));

    return ListTile(
      leading: CachedAvatar(
        photo: asyncAvatar,
        initials: group.name.isNotEmpty ? group.name[0].toUpperCase() : '?',
        size: 50,
      ),
      title: Text(group.name),
      subtitle: Text(subtitle).mono,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}

/// A menu option displayed in [_OptionsSheet].
class MenuOption {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  const MenuOption({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });
}

/// A bottom-sheet listing action options for a contact or group.
///
/// Shows a [title] at the top and a vertical list of [MenuOption] tiles.
/// Destructive options are displayed in red.
class OptionsSheet extends StatelessWidget {
  final String title;
  final List<MenuOption> options;

  const OptionsSheet({super.key, required this.title, required this.options});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 16),
            child: shadcn.Text(title).h4,
          ),
          ...options.map(
            (opt) => ListTile(
              leading: Icon(
                opt.icon,
                color: opt.isDestructive ? Colors.red : null,
              ),
              title: Text(
                opt.label,
                style: opt.isDestructive
                    ? const TextStyle(color: Colors.red)
                    : null,
              ),
              onTap: opt.onTap,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
