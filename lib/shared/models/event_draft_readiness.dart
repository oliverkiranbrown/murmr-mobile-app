import 'package:murmr_mobile_app/shared/models/murmr_event.dart';

/// Flow-readiness rules for the event-creation draft.
///
/// Kept out of `murmr_event.dart` (which is pinned at its current length by the
/// file-length gate) because these are rules about the *creation flow*, not
/// invariants of a persisted event.
extension EventDraftReadiness on MurmrEvent {
  /// Whether this draft has the minimum data needed before inviting people.
  ///
  /// A title and a start date are both required so the invite and confirm steps
  /// can never show an unnamed or undated event, which used to leave just one
  /// unhelpful error on the final page (issue #75).
  ///
  /// Returns `true` when [MurmrEvent.title] is not blank **and**
  /// [MurmrEvent.startDate] is set; `false` otherwise.
  bool get isReadyToInvite =>
      title.trim().isNotEmpty && startDate != null;
}
