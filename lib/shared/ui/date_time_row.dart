import 'package:shadcn_flutter/shadcn_flutter.dart';

const double _inputHeight = 42;
const double _labelWidth = 55;


class DateTimeRow extends StatelessWidget {
  final String label;
  final Widget datePicker;
  final Widget timePicker;

  const DateTimeRow({super.key, 
    required this.label,
    required this.datePicker,
    required this.timePicker,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        /// Fixed label column (prevents shifting)
        SizedBox(
          width: _labelWidth,
          child: Text(
            label,
            // style: const TextStyle(
            //   fontWeight: FontWeight.w500,
            // ),
          ),
        ),

        const SizedBox(width: 20),

        /// Inputs area
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              /// Date (forced height)
              Flexible(
                flex: 3,
                child: SizedBox(
                  height: _inputHeight,
                  child: datePicker,
                ),
              ),

              const SizedBox(width: 8),

              /// Time (forced height + fixed width)
              SizedBox(
                width: 92,
                height: _inputHeight,
                child: timePicker,
              ),
            ],
          ),
        ),
      ],
    );
  }
}