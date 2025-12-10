//import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Fill up this form baby! 
/// 
/// Please write docstrings so can both know what's 
/// going on <3
Widget buildEventCreationForm(BuildContext context) {
  return Container(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Create Event').h1,
        SizedBox(height: 16),
        Text('Fill this with wonder and joy plz Eddy ❤️'),
      ],
    ),
  );
}
