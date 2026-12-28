// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';
Future<void> deliver(Uint8List bytes,String name) async {
  final url=html.Url.createObjectUrlFromBlob(html.Blob([bytes],'application/pdf'));
  final a=html.AnchorElement(href:url)..download=name..style.display='none';
  html.document.body!.append(a);
  a.click();
  a.remove();
  Timer(const Duration(seconds:45),()=>html.Url.revokeObjectUrl(url));
}
