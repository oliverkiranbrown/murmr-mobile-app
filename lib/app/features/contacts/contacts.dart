import 'package:shadcn_flutter/shadcn_flutter.dart';

class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Contacts Page'),
            Icon(BootstrapIcons.people)
          ],
        ),
      )
    );
  }
}