import 'package:shadcn_flutter/shadcn_flutter.dart';

class BaseOnboardingScreen extends StatelessWidget {
  final int index;
  final int length;
  final Widget child;
  
  const BaseOnboardingScreen({
    super.key, 
    required this.index, 
    required this.length, 
    required this.child
  });
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      footers: [
        Center(
          child: DotIndicator(
            index: index, 
            length: length,
            padding: EdgeInsets.all(24),
            spacing: 24,
            dotBuilder: (context, index, active) {
              return Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: active ? Colors.orange : Colors.neutral,
                  shape: BoxShape.circle
                ),
              );
            },
          ),
        )
      ],
      child: child
    );
  }
}