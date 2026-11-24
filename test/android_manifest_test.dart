import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();

  test('Android otomatik yedeği açıktır', () {
    expect(manifest, contains('android:allowBackup="true"'));
  });

  test('ana manifest internet izni istemez', () {
    expect(manifest, isNot(contains('android.permission.INTERNET')));
  });
}
