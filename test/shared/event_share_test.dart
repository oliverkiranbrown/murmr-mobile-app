import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:murmr_mobile_app/shared/event_share.dart';

void main() {
  // `event_share.dart` reads ENVIRONMENT lazily on first use; seeding PROD here
  // makes the URLs below deterministic and avoids the production fallback being
  // overridden by whatever .env `flutter test` happens to pick up.
  setUpAll(() {
    dotenv.loadFromString(envString: 'ENVIRONMENT=PROD');
  });

  group('eventShareUrl', () {
    test('strips the ! prefix and the server name from the room ID', () {
      expect(
        eventShareUrl('!abc123XYZ:murmr.coop'),
        'https://murmr.coop/e/abc123XYZ',
      );
    });

    test('keeps the local part intact when it contains no colon', () {
      expect(eventShareUrl('!plain'), 'https://murmr.coop/e/plain');
    });
  });

  group('eventShareDisplayUrl', () {
    test('returns the short label shown in the share sheet', () {
      expect(
        eventShareDisplayUrl('!abc123XYZ:murmr.coop'),
        'murmr.coop/e/abc123XYZ',
      );
    });
  });

  group('eventShareMessage', () {
    test('names the event and appends the URL', () {
      expect(
        eventShareMessage('https://murmr.coop/e/abc', 'Rooftop BBQ'),
        'Come down to Rooftop BBQ if you can make it <3 '
        'https://murmr.coop/e/abc',
      );
    });

    test('falls back to "an event" when the title is blank', () {
      expect(
        eventShareMessage('https://murmr.coop/e/abc', '   '),
        contains('Come down to an event '),
      );
    });

    test('is not personalised per invitee (#73)', () {
      // The same copy is sent to everyone, so there is no per-person greeting
      // and repeated sends produce identical text.
      const url = 'https://murmr.coop/e/abc';
      final first = eventShareMessage(url, 'Rooftop BBQ');
      final second = eventShareMessage(url, 'Rooftop BBQ');

      expect(first, second);
      for (final greeting in ['Hey ', 'Hi ', 'Yo ']) {
        expect(first, isNot(contains(greeting)));
      }
    });
  });
}
