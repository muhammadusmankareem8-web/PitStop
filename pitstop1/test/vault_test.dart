import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import '../lib/vault_logic.dart';
import '../lib/vault.dart';

void main(){
  test('screen and date boundaries',(){
    expect(const DocsScr(),isA<DocsScr>());
    final now=DateTime(2026,12,23,22);
    expect(daysLeft(DateTime(2026,12,22),now),-1);
    expect(daysLeft(DateTime(2026,12,23),now),0);
    expect(daysLeft(DateTime(2027,1,22),now),30);
  });
  test('files and limits',(){
    expect(fileKind(Uint8List.fromList(ascii.encode('%PDF-1.7\n%%EOF'))),'PDF');
    expect(fileKind(Uint8List.fromList([137,80,78,71,13,10,26,10])),'PNG');
    expect(fileKind(Uint8List.fromList([255,216,255])),'JPG');
    expect(()=>fileKind(Uint8List(12)),throwsFormatException);
    expect(()=>fileKind(Uint8List(fileLimit+1)),throwsFormatException);
    expect(fitsVehicle({},[{'size':vaultLimit+1}],[]),isFalse);
    expect(fitsVehicle({'other':'a' * 910000},[],[]),isFalse);
  });
  test('editing and deleting only touch this renewal',(){
    final first=<String,dynamic>{'n':'Insurance','e':'23 Dec 2026','vaultId':'a'};
    final updated={...first,'e':'23 Dec 2027'};
    final list=linkedReminders([{'t':'Service'}],null,first,'Honda');
    final changed=linkedReminders(list,first,updated,'Honda');
    expect(changed.length,2);
    expect(changed.last['d'],updated['e']);
    expect(linkedReminders(changed,updated,null,'Honda').single['t'],'Service');
  });
}
