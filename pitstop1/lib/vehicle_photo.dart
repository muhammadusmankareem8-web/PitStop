import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:file_selector/file_selector.dart';

const maxInput = 5 * 1024 * 1024;
const maxPreview = 160 * 1024;

Future<String?> selectVehiclePhoto() async {
  const formats = XTypeGroup(
    label: 'Vehicle photos',
    extensions: ['jpg', 'jpeg', 'png'],
    mimeTypes: ['image/jpeg', 'image/png'],
    uniformTypeIdentifiers: ['public.jpeg', 'public.png'],
  );
  final file = await openFile(acceptedTypeGroups: [formats]);
  if (file == null) return null;
  if (await file.length() > maxInput) {
    throw const FormatException('Please choose a photo up to 5 MB.');
  }
  return preparePhoto(await file.readAsBytes());
}

Future<String> preparePhoto(Uint8List bytes) async {
  if (bytes.length > maxInput) {
    throw const FormatException('Please choose a photo up to 5 MB.');
  }
  const png = [137, 80, 78, 71, 13, 10, 26, 10];
  final validPng = bytes.length >= 8 &&
      List.generate(8, (i) => bytes[i] == png[i]).every((b) => b);
  final validJpg = bytes.length > 3 && bytes[0] == 255 &&
      bytes[1] == 216 && bytes[2] == 255;
  if (!validPng && !validJpg) {
    throw const FormatException('Select a valid JPG or PNG photo.');
  }
  // Only store a small re-encoded preview alongside the vehicle history.
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  try {
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    try {
      final w = descriptor.width, h = descriptor.height;
      if (w * h > 40000000) {
        throw const FormatException('Please resize this photo below 40 megapixels.');
      }
      for (final edge in [512, 360, 256, 192, 144]) {
        final scale = (edge / (w > h ? w : h)).clamp(0.0, 1.0);
        final codec = await descriptor.instantiateCodec(
          targetWidth: (w * scale).round().clamp(1, edge).toInt(),
          targetHeight: (h * scale).round().clamp(1, edge).toInt(),
        );
        try {
          final frame = await codec.getNextFrame();
          try {
            final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
            if (data != null && data.lengthInBytes <= maxPreview) {
              return base64Encode(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
            }
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      }
    } finally {
      descriptor.dispose();
    }
  } finally {
    buffer.dispose();
  }
  throw const FormatException('Photo could not be resized. Try another image.');
}
