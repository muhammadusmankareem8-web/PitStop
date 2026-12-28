import 'dart:convert';
import 'dart:typed_data';

typedef VaultRow = Map<String, dynamic>;
const fileLimit = 400 * 1024;
const vaultLimit = 480 * 1024;

String fileKind(Uint8List bytes) {
  bool starts(List<int> signature) {
    if (bytes.length < signature.length) return false;
    for (var i = 0; i < signature.length; i++) {
      if (bytes[i] != signature[i]) return false;
    }
    return true;
  }
  if (bytes.length > fileLimit) throw const FormatException('Choose a file up to 400 KiB.');
  if (starts([255,216,255])) return 'JPG';
  if (starts([137,80,78,71,13,10,26,10])) return 'PNG';
  if (starts([37,80,68,70,45]) &&
      latin1.decode(bytes.sublist(bytes.length > 2048 ? bytes.length-2048 : 0)).contains('%%EOF')) {
    return 'PDF';
  }
  throw const FormatException('Choose a valid JPG, PNG or PDF.');
}

int daysLeft(DateTime expiry, DateTime today) {
  DateTime day(DateTime d) => DateTime.utc(d.year,d.month,d.day);
  return day(expiry).difference(day(today)).inDays;
}

int vaultBytes(List<VaultRow> rows) =>
    rows.fold<int>(0,(sum,r)=>sum + ((r['size'] as int?) ?? 0));

List<VaultRow> linkedReminders(List<VaultRow> source, VaultRow? old,
    VaultRow? replacement, String vehicle) {
  final id = old?['vaultId'] ?? replacement?['vaultId'];
  final result = <VaultRow>[];
  for (final r in source) {
    if (id != null && r['vaultId'] == id) continue;
    result.add(r);
  }
  if (replacement != null) {
    result.add({'t':"Renew ${replacement['n']}",'d':replacement['e'],
      'v':vehicle, 'done':false, 'vaultId':id});
  }
  return result;
}

bool fitsVehicle(Map vehicle, List<VaultRow> docs, List<VaultRow> reminders) =>
    vaultBytes(docs) <= vaultLimit &&
    utf8.encode(jsonEncode({...vehicle,'docs':docs,'reminders':reminders})).length <= 880*1024;
