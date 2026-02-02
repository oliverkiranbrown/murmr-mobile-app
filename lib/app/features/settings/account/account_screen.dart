
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

class AccountSettingsScreen extends HookConsumerWidget {
  const AccountSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    return Scaffold(
      appBar: AppBar(
        title: shadcn.Text('Account').h4,
      ),
      body: shadcn.ShadcnUI(
        child: Padding(
          padding: EdgeInsetsGeometry.all(16),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Coming soon').h4,
                Text('Will have more complex account settings')
              ],
            )
          )
        )
      )
    );
  }
}

