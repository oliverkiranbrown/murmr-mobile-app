import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Screen for Settings
/// 
/// TODO:
/// - Add a profile management section once user authentication working. 
/// - Ability to update main location / location preferences. 
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: shadcn.Text('Settings').h4,
      ),
      body: shadcn.ShadcnUI(
        child: Center(
          child: Icon(Icons.ac_unit_outlined),
        ),
      ),
    );
  }
}