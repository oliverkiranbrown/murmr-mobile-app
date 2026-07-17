import 'package:flutter_test/flutter_test.dart';
import 'package:murmr_mobile_app/ui/components/tab_page_view.dart';

void main() {
  group('isBranchRootPath', () {
    test('returns true for /settings', () {
      expect(isBranchRootPath('/settings'), isTrue);
    });

    test('returns true for /home', () {
      expect(isBranchRootPath('/home'), isTrue);
    });

    test('returns true for /contacts', () {
      expect(isBranchRootPath('/contacts'), isTrue);
    });

    test('returns false for /contacts/search', () {
      expect(isBranchRootPath('/contacts/search'), isFalse);
    });

    test('returns false for /settings/profile_settings', () {
      expect(isBranchRootPath('/settings/profile_settings'), isFalse);
    });

    test('returns false for /contacts/abc123', () {
      expect(isBranchRootPath('/contacts/abc123'), isFalse);
    });

    test('returns false for empty string', () {
      expect(isBranchRootPath(''), isFalse);
    });

    test('returns false for /event', () {
      expect(isBranchRootPath('/event'), isFalse);
    });
  });
}
