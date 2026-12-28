import 'pit_preferences.dart';
import 'package:flutter/material.dart';
import 'core.dart';

typedef AlertRow=Map<String,dynamic>;
const leadDays={'On the day':0,'1 day before':1,'3 days before':3,'1 week before':7};
const intervals={'Monthly':1,'Every 6 months':6,'Yearly':12};

int remainingDays(AlertRow r,DateTime now){
  final d=parseDay(r['d']);
  return DateTime.utc(d.year,d.month,d.day).difference(DateTime.utc(now.year,now.month,now.day)).inDays;
}

bool reached(AlertRow r,num km)=>r['odo'] is num && km>=r['odo'];
String? reminderStage(AlertRow r,num km,DateTime now){
  if(r['done']==true) return null;
  if(reached(r,km)) return 'Mileage reached';
  final days=remainingDays(r,now);
  final lead=leadDays[r['notify']]??(r['vaultId']!=null?7:1);
  if(days<0) return 'Overdue';
  if(days==0) return 'Due today';
  if(days>lead) return null;
  return days==1?'Due tomorrow':'Due in $days days';
}

AlertRow? completeReminder(AlertRow r,DateTime now,num km){
  if(r['done']==true) return null;
  r['done']=true;
  final step=intervals[r['repeat']];
  if(step==null || r['vaultId']!=null) return null;
  final due=parseDay(r['d']);
  final anchor=(r['anchorDay'] as int?)??due.day;
  var shift=step;
  late DateTime next;
  do {
    final last=DateTime(due.year,due.month+shift+1,0).day;
    next=DateTime(due.year,due.month+shift,anchor>last?last:anchor);
    shift+=step;
  }while(!next.isAfter(DateTime(now.year,now.month,now.day)));
  final copy=<String,dynamic>{...r,'done':false,'d':fmt(next),'anchorDay':anchor};
  copy.remove('seenStage');
  copy.remove('read');
  if(reached(r,km)) copy.remove('odo');
  return copy;
}

class Notice {
  final String title,detail,route,stage;
  final List<AlertRow> rows;
  Notice(this.title,this.detail,this.route,this.stage,this.rows);
  bool get unread=>rows.any((r)=>r['read']!=true || (r['seenStage']??'')!=stage);
  void mark(){
    for(final r in rows){r['read']=true;r['seenStage']=stage;}
  }
}

List<Notice> notices(AppState app,DateTime now){
  if(!app.notif || app.vehicles.isEmpty) return [];
  final result=<Notice>[];
  final reminders=[...app.reminders]..sort((a,b)=>parseDay(a['d']).compareTo(parseDay(b['d'])));
  for(final r in reminders){
    final stage=reminderStage(r,app.v['km'],now);
    if(stage==null) continue;
    final key=stage.startsWith('Due in')?'Soon':stage;
    result.add(Notice(r['t'],"$stage · ${r['d']}",'/reminders',key,[r]));
  }
  for(final b in app.bookings){
    final state=b['st']=='Upcoming'?(b['confirmed']==true?'Confirmed by you':'Awaiting confirmation'):b['st'];
    result.add(Notice("${b['w']} · $state","${b['d']} · ${b['t']??''} PKT",'/bookings',"${b['d']} / ${b['t']} / $state",[b]));
  }
  final groups=<String,List<AlertRow>>{};
  for(final scan in app.scans){
    if(scan['bill']==true && scan['total'] is num){
      final key="${scan['d']}|${scan['total']}";
      (groups[key]??=<AlertRow>[]).add(scan);
    }else{
      result.add(Notice(scan['t']??'Scan',scan['d']??'','/scans','',[scan]));
    }
  }
  final ids=app.expenses.map((e)=>e['scanId']).whereType<String>().toSet();
  for(final group in groups.values){
    final first=group.first;
    final saved=group.where((s)=>ids.contains(s['scanId'])).length;
    final count=group.length;
    result.add(Notice("Bill · ${rs(first['total'])}","${first['d']} · $count ${count==1?'scan':'scans'} · $saved saved as expenses",
      '/scans','',group));
  }
  return result;
}

class NotifScr extends StatelessWidget {
  const NotifScr({super.key});
  @override
  Widget build(BuildContext c)=>Pg('Notifications',(){
    if(!S.notif) return [const Head('Notifications are off.','Enable Notifications in Settings to see updates.')];
    final items=notices(S,DateTime.now());
    final unread=items.where((i)=>i.unread).length;
    return [
      Head('Your updates',"${S.vehicles.isEmpty?'':S.v['name']} · $unread unread"),
      if(unread>0) Align(alignment:Alignment.centerRight,child:TextButton(
        onPressed:(){for(final i in items){i.mark();}S.upd();},child:const PitText('Mark all as read'))),
      if(items.isEmpty) const PitText('No updates yet.'),
      for(final item in items) Card2(onTap:(){
        if(item.unread){item.mark();S.upd();}
        go(c,item.route);
      },ListTile(title:PitText(item.title,translate:false),subtitle:PitText(item.detail),
        trailing:item.unread?const CircleAvatar(radius:5,backgroundColor:teal):null))
    ];
  });
}

class RemindersScr extends StatefulWidget {
  const RemindersScr({super.key});
  @override
  State<RemindersScr> createState()=>_ReminderList();
}
class _ReminderList extends State<RemindersScr>{
  String tab='Upcoming';
  void finish(AlertRow r){
    final next=completeReminder(r,DateTime.now(),S.v['km']);
    if(next!=null) S.reminders.add(next);
    S.upd();
    toast(context,next==null?'Reminder completed.':"Next reminder · ${next['d']}");
  }
  @override
  Widget build(BuildContext c)=>Pg('Reminders',fab:S.vehicles.isEmpty?null:FloatingActionButton.extended(
    onPressed:()=>go(c,'/addreminder'),backgroundColor:navy,foregroundColor:Colors.white,
    icon:const Icon(Icons.add),label:const PitText('Add Reminder')),(){
    if(S.vehicles.isEmpty) return [const PitText('Add a vehicle first.')];
    final now=DateTime.now();
    final km=S.v['km'] as num;
    final rows=S.reminders.where((r){
      if(r['done']==true) return tab=='Completed';
      final lateTask=remainingDays(r,now)<0 || reached(r,km);
      return tab==(lateTask?'Overdue':'Upcoming');
    }).toList()..sort((a,b)=>parseDay(a['d']).compareTo(parseDay(b['d'])));
    return [
      const Head('Stay one step ahead.','Small reminders. Smoother journeys.'),
      Wrap(spacing:8,children:[for(final v in ['Upcoming','Overdue','Completed'])
        ChoiceChip(label:PitText(v),selected:tab==v,showCheckmark:false,selectedColor:navy,
          labelStyle:TextStyle(color:tab==v?Colors.white:navy),onSelected:(_)=>setState((){tab=v;}))]),
      const SizedBox(height:12),
      if(rows.isEmpty) const PitText('No reminders here yet.'),
      for(final r in rows) Card2(Row(children:[
        IBox(r['vaultId']==null?Icons.build_rounded:Icons.description_rounded,c:amber),
        const SizedBox(width:10),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          PitText(r['d'],style:const TextStyle(color:mute)),
          PitText(r['t'],translate:false,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16)),
          PitText(r['v']??S.v['name'],style:const TextStyle(color:mute)),
          if(r['odo']!=null) PitText("${r['odo']} km"),
          if(intervals.containsKey(r['repeat'])) PitText(r['repeat']),
          if(reminderStage(r,km,now)!=null) PitText(reminderStage(r,km,now)!,style:TextStyle(color:tab=='Overdue'?red:navy)),
        ])),
        if(r['done']!=true) TextButton(onPressed:()=>finish(r),child:const PitText('Done'))
        else const Tag('DONE',teal)
      ])),
      const SizedBox(height:90)
    ];
  });
}
