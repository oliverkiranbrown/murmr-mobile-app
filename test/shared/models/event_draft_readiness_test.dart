import 'package:flutter_test/flutter_test.dart';
import 'package:murmr_mobile_app/shared/models/event_draft_readiness.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';

void main() {
  group('MurmrEvent.isReadyToInvite (#75)', () {
    test('is false for a fresh draft', () {
      expect(const MurmrEvent().isReadyToInvite, isFalse);
    });

    test('is false when only the title is set', () {
      const draft = MurmrEvent(title: 'Rooftop BBQ');
      expect(draft.isReadyToInvite, isFalse);
    });

    test('is false when only the start date is set', () {
      final draft = MurmrEvent(startDate: DateTime(2026, 3, 14));
      expect(draft.isReadyToInvite, isFalse);
    });

    test('is false when the title is only whitespace', () {
      final draft = MurmrEvent(
        title: '   ',
        startDate: DateTime(2026, 3, 14),
      );
      expect(draft.isReadyToInvite, isFalse);
    });

    test('is true once a title and a start date are both present', () {
      final draft = MurmrEvent(
        title: 'Rooftop BBQ',
        startDate: DateTime(2026, 3, 14),
      );
      expect(draft.isReadyToInvite, isTrue);
    });
  });
}
