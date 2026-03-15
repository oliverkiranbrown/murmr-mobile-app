import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';


class MurmrEditEventCard extends HookWidget {
  const MurmrEditEventCard({
    super.key,
    required this.event,
  });

  final MurmrEvent event;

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
  

  // @override
  // Widget build(BuildContext context) {
  //   return Card(
  //     filled: true,
  //     fillColor: Colors.gray.shade50,
  //     borderRadius: const BorderRadius.all(Radius.circular(6)),
  //     borderColor: Colors.black.withValues(alpha: .06),
  //     borderWidth: 1,
  //     child: Padding(
  //       padding: const EdgeInsets.all(20),
  //       child: Column(
  //         crossAxisAlignment: CrossAxisAlignment.start,
  //         children: [

  //           /// --- Title
  //           Center(
  //             child: Text(
  //               event.title.isEmpty ? "Untitled Event" : event.title,
  //             ).h3,
  //           ),

  //           const SizedBox(height: 12),

  //           /// --- Description
  //           if (event.description.isNotEmpty)
  //             Center(
  //               child: Text(event.description).muted,
  //             ),

  //           if (event.description.isNotEmpty)
  //             const SizedBox(height: 16),

  //           const Divider(),
  //           const SizedBox(height: 12),

  //           /// --- Start
  //           Row(
  //             children: [
  //               const Icon(Icons.play_arrow, size: 18),
  //               const SizedBox(width: 8),
  //               const Text(
  //                 "Start:",
  //                 style: TextStyle(fontWeight: FontWeight.w600),
  //               ),
  //               const SizedBox(width: 8),
  //               Text(_formatDateTime(event.startDate, event.startTime)),
  //             ],
  //           ),

  //           const SizedBox(height: 10),

  //           /// --- End
  //           if (event.hasEndTime)
  //             Row(
  //               children: [
  //                 const Icon(Icons.stop, size: 18),
  //                 const SizedBox(width: 8),
  //                 const Text(
  //                   "End:",
  //                   style: TextStyle(fontWeight: FontWeight.w600),
  //                 ),
  //                 const SizedBox(width: 8),
  //                 Text(_formatDateTime(event.endDate, event.endTime)),
  //               ],
  //             ),

  //           if (event.hasEndTime)
  //             const SizedBox(height: 12),

  //           /// --- Location
  //           if (event.location.isNotEmpty) ...[
  //             const Divider(),
  //             const SizedBox(height: 12),

  //             Row(
  //               children: [
  //                 const Icon(Icons.location_on, size: 18),
  //                 const SizedBox(width: 8),

  //                 Expanded(
  //                   child: Text(event.location),
  //                 ),
  //               ],
  //             ),

  //             const SizedBox(height: 12),
  //           ],

  //           /// --- Invitees
  //           const Divider(),
  //           const SizedBox(height: 12),

  //           Row(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               const Icon(Icons.group, size: 18),
  //               const SizedBox(width: 8),

  //               Expanded(
  //                 child: Column(
  //                   crossAxisAlignment: CrossAxisAlignment.start,
  //                   children: [

  //                     Text(
  //                       "Invited (${event.invitedUsers.length})",
  //                       style: const TextStyle(
  //                         fontWeight: FontWeight.w600,
  //                       ),
  //                     ),

  //                     const SizedBox(height: 6),

  //                     if (event.invitedUsers.isEmpty)
  //                       const Text("No one invited yet").muted,

  //                     if (event.invitedUsers.isNotEmpty)
  //                       Wrap(
  //                         spacing: 6,
  //                         runSpacing: 6,
  //                         children: [
  //                           for (final user in event.invitedUsers)
  //                             Text(user.displayName ?? user.userId),
  //                         ],
  //                       ),
  //                   ],
  //                 ),
  //               ),
  //             ],
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  }

  /// --- Formatting helper
  // static String _formatDateTime(
  //   DateTime? date,
  //   TimeOfDay? time,
  // ) {
  //   if (date == null) return "TBD";

  //   final dateStr =
  //       "${date.day}/${date.month}/${date.year}";

  //   if (time == null) return dateStr;

  //   final timeStr =
  //       "${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}";

  //   return "$dateStr • $timeStr";
  // }
}