
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/app/features/auth/auth_provider.dart';
import 'package:hudl_mobile_app/app/features/home/home_screen.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

class LocationSettingsScreen extends HookConsumerWidget {
  const LocationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // TODO: implement build
    

    return Scaffold(
      appBar: AppBar(
        title: shadcn.Text('Location').h4,
      ),
      body: shadcn.ShadcnUI(
        child: Padding(
          padding: EdgeInsetsGeometry.all(16),
          child: Center(
            child: Text('Coming soon')
          )
        )
      )
    );
  }
}