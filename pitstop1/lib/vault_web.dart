// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';
import 'package:flutter/material.dart';

Future<void> previewPdf(BuildContext context, Uint8List bytes) async {
  final url = html.Url.createObjectUrlFromBlob(html.Blob([bytes],'application/pdf'));
  html.window.open(url,'_blank');
  Timer(const Duration(minutes:5),()=>html.Url.revokeObjectUrl(url));
}
