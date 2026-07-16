
import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Standalone, reusable search bar.
/// Pure UI: consumer provides the controller and listens to it.
class ContactSearchBar extends StatelessWidget {
  const ContactSearchBar({
    super.key,
    required this.controller,
    this.hintText = 'Search for contacts',
    this.onChanged,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return shadcn.Card(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      borderRadius: BorderRadius.circular(14),
      child: Row(
        children: [
          const Icon(
            shadcn.RadixIcons.magnifyingGlass,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: shadcn.TextField(
              controller: controller,
              onChanged: onChanged,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.search,
              keyboardType: TextInputType.text,
              placeholder: Text(hintText),
            ),
          ),
        ],
      ),
    );
  }
}
