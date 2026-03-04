import 'package:shadcn_flutter/shadcn_flutter.dart';

class FormRow extends StatelessWidget {
  final String label;
  final Widget child;

  const FormRow({
    required this.label,
    required this.child,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 70,
          child: Text(label),
        ),
        Expanded(child: child),
      ],
    );
  }
}