import 'dart:typed_data';
import 'package:printing/printing.dart';
Future<void> deliver(Uint8List bytes,String name) async {
  await Printing.sharePdf(bytes:bytes,filename:name);
}
