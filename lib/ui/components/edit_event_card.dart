import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';


class MurmrEditEventCard extends HookWidget {
  const MurmrEditEventCard({
    super.key,
    required this.event,
    required this.canEdit,
  });

  final MurmrEvent event;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {

    /// --- Did the user create the event? (permissions to edit)
    

    final titleController = useTextEditingController(
      text: event.title
    );
    final descriptionController = useTextEditingController(
      text: event.description
    );
    final locationController = useTextEditingController(
      text: event.location
    );
    
    //final FormController formController = FormController(); 
    return AlertDialog(
      surfaceBlur: 1000,
      leading: IconButton(
        size: ButtonSize.xSmall,
        variance: ButtonVariance.muted,
        icon: Icon(Icons.close), 
        onPressed: () {
          Navigator.of(context).pop();
        },
      ),
      actions: [IconButton(
        size: ButtonSize.xSmall,
        variance: ButtonVariance.muted,
        icon: Icon(Icons.send), 
        onPressed: () {
          Navigator.of(context).pop();
        },
      ),],
      
      /// --- Edit the title
      title: TextField(
        controller: titleController,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        filled: false,
        onChanged: (value) {
          // Handle title changes here
        },
      ),

      /// --- Main body of form
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: descriptionController,
            onChanged: (value) {
              // Handle description changes here
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: locationController,
            onChanged: (value) {
              // Handle location changes here
            },
          ),
            Text(event.description).muted,  
        ],
      ),
    );
  }
} 