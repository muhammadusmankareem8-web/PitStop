import 'dart:js_interop';

@JS('pitStopPickPhoto')
external JSPromise<JSString> _pickPhoto();

Future<String?> selectVehiclePhoto() async {
  final result = (await _pickPhoto().toDart).toDart;
  if (result.isEmpty) return null;
  if (result.startsWith('error:')) {
    throw FormatException(result.substring(6));
  }
  return result;
}
