import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitstop1/vehicle_photo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Invalid and oversized input are rejected', () async {
    await expectLater(preparePhoto(Uint8List(3)), throwsFormatException);
    await expectLater(preparePhoto(Uint8List(maxInput + 1)), throwsFormatException);
  });
  test('PNG produces a bounded PNG preview', () async {
    final bytes = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
    final preview = base64Decode(await preparePhoto(bytes));
    expect(preview.length, lessThanOrEqualTo(maxPreview));
    expect(preview.take(4), [137, 80, 78, 71]);
  });
}
