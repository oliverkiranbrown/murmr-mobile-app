import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/onboarding/base_onboarding_screen.dart';
import 'package:murmr_mobile_app/shared/providers/onboarding_flow_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

class WelcomeScreen extends ConsumerWidget {

  final int index;
  final int length;

  const WelcomeScreen({
    super.key, 
    required this.index, 
    required this.length
  }); 

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BaseOnboardingScreen(
      index: index, 
      length: length, 
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Text( 
              'Welcome to Murmr!', 
              style: TextStyle(
                fontSize: 32, 
                fontWeight: FontWeight.bold
              ),  
              textAlign: TextAlign.center,
            ),

            Icon(LucideIcons.bird, size: 200, color: Colors.orange),

            PrimaryButton(child:  Text('Get Started'), onPressed: () {
              ref
                .read(onboardingPageProvider.notifier)
                .next();
            })
          ]
        )
      )
    );
  }
}
