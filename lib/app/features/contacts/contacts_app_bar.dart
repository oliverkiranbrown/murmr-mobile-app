import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// App bar for the contacts screen: title, the add-contact action and the
/// search affordance above the list.
///
/// Split out of [ContactsScreen] so the screen itself only has to describe
/// how the list is composed.
class ContactsAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Creates the contacts app bar.
  const ContactsAppBar({super.key});

  /// Toolbar height plus the 80px search row in [bottom].
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 80);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: SafeArea(top: true, child: shadcn.Text('Contacts').h4),
      actions: [
        shadcn.IconButton.link(
          icon: Icon(shadcn.BootstrapIcons.personAdd),
          size: shadcn.ButtonSize(1.2),
          onPressed: () {
            GoRouter.of(context).go('/contacts/requests');
          },
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(80),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: shadcn.Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                GoRouter.of(context).go('/contacts/search');
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Icon(
                      shadcn.RadixIcons.magnifyingGlass,
                      size: 18,
                      color: Colors.grey[600],
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Search for contacts',
                      style: TextStyle(color: Colors.grey[600], fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
