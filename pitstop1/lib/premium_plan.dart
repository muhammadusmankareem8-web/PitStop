import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class DemoPlan {
  final DateTime start;
  final String method;
  final bool cancelled;
  const DemoPlan(this.start,this.method,{this.cancelled=false});
  DateTime get end {
    final last=DateTime(start.year,start.month+2,0).day;
    return DateTime(start.year,start.month+1,start.day>last?last:start.day,
      start.hour,start.minute,start.second,start.millisecond);
  }
  bool active(DateTime now)=>!cancelled && !now.isBefore(start) && now.isBefore(end);
  DemoPlan cancel()=>DemoPlan(start,method,cancelled:true);
  String get reference=>'DEMO-${start.millisecondsSinceEpoch}';
  static String key(String uid)=>'pitstop.demo.v1.$uid';
  Future<void> save(String uid) async {
    final prefs=await SharedPreferences.getInstance();
    final ok=await prefs.setString(key(uid),jsonEncode({'time':start.millisecondsSinceEpoch,
      'method':method,'cancelled':cancelled}));
    if(!ok) throw StateError('Local storage unavailable');
  }
  static Future<DemoPlan?> load(String? uid) async {
    if(uid==null) return null;
    try{
      final raw=(await SharedPreferences.getInstance()).getString(key(uid));
      if(raw==null) return null;
      final m=jsonDecode(raw);
      return DemoPlan(DateTime.fromMillisecondsSinceEpoch(m['time']),m['method'],cancelled:m['cancelled']==true);
    }catch(_){return null;}
  }
}
