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

  test('mağaza ve web bağlantılarını açabilmek için sorgu tanımlıdır', () {
    expect(manifest, contains('android:scheme="market"'));
    expect(manifest, contains('android:scheme="https"'));
  });

  test('uygulama adı Yontu ve uyarlanabilir ikonu vardır', () {
    expect(manifest, contains('android:label="Yontu"'));
    expect(
      File(
        'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
      ).existsSync(),
      isTrue,
    );
  });
}
