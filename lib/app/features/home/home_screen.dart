import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Today').h1,
            Icon(BootstrapIcons.house),
            SizedBox(
              height: 400,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              runAlignment: WrapAlignment.center,
              children: [
                PrimaryButton(
                  onPressed: () {},
                  shape: ButtonShape.circle,
                  child: const Icon(Icons.add),
                ),
              ],
            )
            
          ],
        ),
      ),
      
    );
  }
}