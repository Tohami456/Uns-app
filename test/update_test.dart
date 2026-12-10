import 'package:flutter_test/flutter_test.dart';
import 'package:ons/services/update.dart';

void main() {
  test('compareVersions', () {
    expect(compareVersions('1.10.0', '1.9.2'), 1);
    expect(compareVersions('1.4', '1.4.0'), 0);
    expect(compareVersions('1.4.0', '1.5.0'), -1);
  });

  test('newer by build number, else by version name', () {
    UpdateInfo u(String v, int b) =>
        UpdateInfo.fromJson({'version': v, 'build': b, 'url': 'x'});
    const installed = AppVersion('1.4.0', 130);
    expect(u('1.4.0', 131).isNewerThan(installed), isTrue);
    expect(u('1.4.0', 130).isNewerThan(installed), isFalse);
    expect(u('1.5.0', 0).isNewerThan(installed), isTrue);
    expect(u('1.4.0', 0).isNewerThan(installed), isFalse);
  });

  test('notes accept a list or one line', () {
    expect(UpdateInfo.fromJson({'notes': 'سطر'}).notes, ['سطر']);
    expect(UpdateInfo.fromJson({'notes': ['أ', ' ', 'ب']}).notes, ['أ', 'ب']);
  });
}
