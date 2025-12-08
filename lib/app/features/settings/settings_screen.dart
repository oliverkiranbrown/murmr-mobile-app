import 'package:shadcn_flutter/shadcn_flutter.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Settings Page'),
            Icon(BootstrapIcons.alarm)
          ],
        ),
      )
    );
  }
}