import 'pit_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core.dart';
import 'screens.dart' show chips,openLink;
import 'booking_logic.dart';

Future<DateTime?> chooseSlot(BuildContext c,DateTime initial) async {
  final now=pakistanNow();
  final today=DateTime(now.year,now.month,now.day);
  final last=DateTime(now.year+1,now.month,now.day);
  final day=await showDatePicker(context:c,firstDate:today,lastDate:last,
    initialDate:initial.isBefore(now)||initial.isAfter(last)?today:initial);
  if(day==null || !c.mounted) return null;
  final time=await showTimePicker(context:c,initialTime:TimeOfDay.fromDateTime(initial),
    helpText:'Select time in Pakistan');
  if(time==null) return null;
  return DateTime.utc(day.year,day.month,day.day,time.hour,time.minute);
}

bool readyForBooking(BuildContext c){
  if(S.owner==null || S.vehicles.isEmpty){toast(c,'Sign in and choose a vehicle.');return false;}
  if(S.busy || S.dirty){toast(c,'Wait for sync or retry the previous save.');return false;}
  return true;
}

bool validSlot(BuildContext c,DateTime slot,Map? editing){
  if(!slot.isAfter(pakistanNow())){toast(c,'Choose a future time in Pakistan.');return false;}
  if(occupied(S.bookings,fmt(slot),timeLabel(slot),editing)){
    toast(c,'This vehicle already has a visit at that time.');return false;
  }
  return true;
}

Future<bool> syncBooking(BuildContext c) async {
  final owner=S.owner;
  S.upd();
  await S.pending;
  if(!c.mounted || owner!=S.owner) return false;
  if(S.issue!=null || S.dirty){
    toast(c,'Not synced. Retry above, then check My Bookings.');return false;
  }
  return true;
}

class BookScr extends StatefulWidget {
  const BookScr({super.key});
  @override
  State<BookScr> createState()=>_BookForm();
}
class _BookForm extends State<BookScr>{
  final notes=TextEditingController();
  String service='Oil change';
  DateTime? slot;
  bool submitted=false;
  late final Map? workshop=S.ws>=0 && S.ws<S.workshops.length?S.workshops[S.ws]:null;
  @override
  void dispose(){notes.dispose();super.dispose();}

  Future<void> save() async {
    final w=workshop;
    final chosen=slot;
    if(submitted || w==null || !readyForBooking(context)) return;
    if(chosen==null){toast(context,'Choose a date and time.');return;}
    if(!validSlot(context,chosen,null)) return;
    if(notes.text.length>300){toast(context,'Keep notes within 300 characters.');return;}
    setState((){submitted=true;});
    S.bookings.insert(0,{
      'osmId':w['id'],'w':w['n'],'address':w['a'],'phone':w['phone'],
      's':"$service · ${S.v['name']}",'d':fmt(chosen),'t':timeLabel(chosen),
      'slot':chosen.millisecondsSinceEpoch,'notes':notes.text.trim(),
      'st':'Upcoming','confirmed':false,
    });
    final ok=await syncBooking(context);
    if(!mounted || !ok) return;
    Navigator.pushNamedAndRemoveUntil(context,'/bookings',(r)=>r.settings.name=='/shell');
  }

  @override
  Widget build(BuildContext c)=>Pg('Book a visit',(){
    final w=workshop;
    if(w==null || S.vehicles.isEmpty) return [Btn('Find a workshop',()=>go(c,'/map'))];
    if(submitted) return [const PitText('Check your booking before creating another request.'),
      Btn('My Bookings',()=>go(c,'/bookings'))];
    return [
      Head(w['n'],w['a']??''),
      const PitText('Choose a preferred time. After saving, contact the workshop from My Bookings to check availability.'),
      const SizedBox(height:16),
      Dd('Vehicle',S.v['plate'],[for(final v in S.vehicles) v['plate'] as String],(x){
        S.sel=S.vehicles.indexWhere((v)=>v['plate']==x);S.upd();
      }),
      Dd('Service type',service,const ['Oil change','Diagnostics','AC service','Engine repair','Brake service','Tyres','General service'],(x)=>setState((){service=x;})),
      Btn(slot==null?'Choose date and time':"${fmt(slot!)} · ${timeLabel(slot!)} PKT",() async {
        final now=pakistanNow();
        final value=await chooseSlot(c,slot??DateTime.utc(now.year,now.month,now.day+1,10));
        if(value!=null && c.mounted && validSlot(c,value,null)) setState((){slot=value;});
      },out:true,i:Icons.calendar_month),
      Fld('Private notes (optional)',c:notes,lines:3,h:'Up to 300 characters'),
      Btn('Save request',save,i:Icons.event_available),
      const PitText('Saving does not send a message or reserve a slot.',style:TextStyle(color:mute))
    ];
  });
}

class BookingsScr extends StatefulWidget {
  const BookingsScr({super.key});
  @override
  State<BookingsScr> createState()=>_Visits();
}
class _Visits extends State<BookingsScr>{
  String tab='Upcoming';
  Future<void> change(Map b,String action) async {
    if(!readyForBooking(context)) return;
    final vehicle=S.v;
    DateTime? chosen;
    if(action=='Reschedule'){
      final start=b['slot'] is int?DateTime.fromMillisecondsSinceEpoch(b['slot'],isUtc:true):pakistanNow();
      chosen=await chooseSlot(context,start);
      if(chosen==null || !mounted || !validSlot(context,chosen,b)) return;
    }
    if(action=='Complete' && b['slot'] is int && b['slot']>pakistanNow().millisecondsSinceEpoch){
      toast(context,'You can complete this visit after its scheduled time.');return;
    }
    final message=switch(action){
      'Confirm'=>'Has the workshop agreed to this date and time?',
      'Cancel'=>'Cancel this record? Contact the workshop separately to cancel with them.',
      'Reschedule'=>'Change to ${fmt(chosen!)} at ${timeLabel(chosen!)} PKT? Contact the workshop again to confirm.',
      _=>'Has the service been completed?',
    };
    final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
      title:PitText('$action visit'),content:PitText(message),actions:[
        TextButton(onPressed:()=>Navigator.pop(c),child:const PitText('Go back')),
        FilledButton(onPressed:()=>Navigator.pop(c,true),child:PitText(action))
      ]));
    if(!mounted || ok!=true || !readyForBooking(context) || !identical(vehicle,S.v) ||
       !S.bookings.contains(b) || b['st']!='Upcoming') return;
    if(chosen!=null){
      if(!validSlot(context,chosen,b)) return;
      b.addAll({'d':fmt(chosen),'t':timeLabel(chosen),'slot':chosen.millisecondsSinceEpoch,'confirmed':false});
    }else if(action=='Confirm'){
      b['confirmed']=true;
    }else{
      b['st']=action=='Cancel'?'Cancelled':'Completed';
    }
    b.remove('read');
    if(await syncBooking(context) && mounted){
      setState((){tab=b['st'];});toast(context,'Booking updated.');
    }
  }

  Widget visit(int index){
    final b=S.bookings[index];
    final phone=(b['phone']??'').toString().trim();
    final number=mobileNumber(phone);
    final text=bookingText(b);
    final pending=tab=='Upcoming' && b['confirmed']!=true;
    return Card2(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Tag(tab=='Upcoming'?(pending?'Awaiting confirmation':'Confirmed by you'):tab,
          tab=='Cancelled'?red:pending?amber:teal),
      const SizedBox(height:8),
      PitText(b['w'],translate:false,style:const TextStyle(fontSize:18,fontWeight:FontWeight.w800)),
      if(b['address']!=null) PitText(b['address'],style:const TextStyle(color:mute)),
      PitText(b['s']),
      PitText("${b['d']} · ${b['t']} PKT",style:const TextStyle(fontWeight:FontWeight.bold)),
      if((b['notes']??'').toString().isNotEmpty) PitText("Private notes · ${b['notes']}"),
      if(phone.isNotEmpty) SelectableText(phone),
      if(tab=='Upcoming')...[
        const Divider(),
        if(pending)...[
          const PitText('Review the request and verify the number before sending.'),
          SelectableText(text,style:const TextStyle(color:mute)),
          Wrap(children:[
            TextButton(onPressed:() async {
              await Clipboard.setData(ClipboardData(text:text));
              if(mounted) toast(context,'Request copied.');
            },child:const PitText('Copy request')),
            if(number!=null) TextButton(onPressed:()=>openLink(context,
              Uri.https('wa.me','/$number',{'text':text})),child:const PitText('WhatsApp draft')),
            if(phone.isNotEmpty) TextButton(onPressed:()=>openLink(context,Uri(scheme:'tel',path:phone)),child:const PitText('Call'))
          ]),
          TextButton(onPressed:()=>change(b,'Confirm'),child:const PitText('Workshop confirmed')),
        ],
        Wrap(children:[
          TextButton(onPressed:()=>change(b,'Reschedule'),child:const PitText('Reschedule')),
          TextButton(onPressed:()=>change(b,'Cancel'),child:const PitText('Cancel',style:TextStyle(color:red))),
          if(!pending) TextButton(onPressed:()=>change(b,'Complete'),child:const PitText('Complete'))
        ])
      ],
      if(b['review']!=null) PitText("${b['review']['stars']} ★ · ${b['review']['text']}"),
      if(tab=='Completed') TextButton(onPressed:(){S.bk=index;go(context,'/review');},child:const PitText('Review visit'))
    ]));
  }

  @override
  Widget build(BuildContext c)=>Pg('My Bookings',(){
    if(S.vehicles.isEmpty) return [const PitText('Add a vehicle first.')];
    final ids=[for(var i=0;i<S.bookings.length;i++) if(S.bookings[i]['st']==tab)i];
    return [
      Head('Your next pit stops.',"${S.v['name']} · ${S.v['plate']}"),
      Dd('Vehicle',S.v['plate'],[for(final v in S.vehicles) v['plate'] as String],(x){
        S.sel=S.vehicles.indexWhere((v)=>v['plate']==x);S.upd();
      }),
      chips(const ['Upcoming','Completed','Cancelled'],tab,(x)=>setState((){tab=x;})),
      if(ids.isEmpty) const PitText('No visits here yet.'),
      for(final i in ids) visit(i),
      Btn('Find a Mechanic',()=>go(c,'/map'),out:true,i:Icons.location_on)
    ];
  });
}
