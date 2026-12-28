String? mobileNumber(String input) {
  var digits=input.trim().replaceAll(RegExp(r'[ ()-]'),'');
  if(digits.startsWith('+')) digits=digits.substring(1);
  if(digits.startsWith('0092')) digits=digits.substring(2);
  if(digits.startsWith('03')) digits='92${digits.substring(1)}';
  return RegExp(r'^923[0-9]{9}$').hasMatch(digits)?digits:null;
}

String bookingText(Map b) =>
  "Hello ${b['w']}, can you confirm availability for ${b['s']} on ${b['d']} at ${b['t']} (Pakistan time)? Thank you.";

String timeLabel(DateTime d) {
  final hour=d.hour%12;
  return "${hour==0?12:hour}:${d.minute.toString().padLeft(2,'0')} ${d.hour<12?'AM':'PM'}";
}

bool occupied(Iterable<Map> rows,String date,String time,Map? editing) =>
    rows.any((b)=>!identical(b,editing) && b['st']=='Upcoming' && b['d']==date && b['t']==time);

DateTime pakistanNow()=>DateTime.now().toUtc().add(const Duration(hours:5));
