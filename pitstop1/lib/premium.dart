import 'pit_preferences.dart';
import 'package:flutter/material.dart';
import 'core.dart';
import 'premium_plan.dart';
import 'report_data.dart';
import 'report_pdf.dart';
import 'report_mobile.dart' if (dart.library.js_interop) 'report_web.dart';

class PremiumScr extends StatefulWidget {
  const PremiumScr({super.key});
  @override
  State<PremiumScr> createState()=>_Premium();
}

class _Premium extends State<PremiumScr>{
  bool waiting=false;
  Future<void> updatePlan(bool cancel) async {
    final uid=S.owner;
    if(waiting) return;
    if(uid==null){toast(context,'Sign in first to use the demo.');return;}
    final old=S.demoPlan;
    if(cancel && old==null) return;
    setState((){waiting=true;});
    try{
      final choice=cancel?await showDialog<String>(context:context,builder:(c)=>AlertDialog(
        title:const PitText('End demo Premium?'),
        content:const PitText('Premium reports will close immediately. Your vehicles and expenses will stay saved.'),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(c),child:const PitText('Keep plan')),
          TextButton(onPressed:()=>Navigator.pop(c,'cancel'),child:const PitText('End demo'))
        ])):await Navigator.push<String>(context,MaterialPageRoute(builder:(_)=>const _Checkout()));
      if(!mounted || uid!=S.owner || choice==null) return;
      final next=cancel?old!.cancel():DemoPlan(DateTime.now(),choice);
      await next.save(uid);
      if(uid!=S.owner) return;
      S.setDemoPlan(next);
      if(mounted) toast(context,cancel?'Demo cancelled.':'Demo active. No payment taken.');
    }catch(_){if(mounted) toast(context,'Could not save the demo. Check browser storage.');}
    finally{if(mounted) setState((){waiting=false;});}
  }

  Future<void> annual(Spending report) async {
    if(waiting || !S.premium || S.vehicles.isEmpty) return;
    if(S.busy || S.dirty){toast(context,'Finish syncing first.');return;}
    final uid=S.owner,id=S.v['id'];
    setState((){waiting=true;});
    try{
      final bytes=await expensePdf(report,"${S.v['name']} / ${S.v['plate']}");
      if(!mounted || uid!=S.owner || !S.premium || S.vehicles.isEmpty || id!=S.v['id']) return;
      await deliver(bytes,'PitStop-12-months-${DateTime.now().year}.pdf');
    }catch(_){if(mounted) toast(context,'Unable to export. Please retry.');}
    finally{if(mounted) setState((){waiting=false;});}
  }

  Widget benefits(){
    if(S.vehicles.isEmpty) return Btn('Add a vehicle',()=>go(context,'/addvehicle'));
    final now=DateTime.now();
    final report=Spending(S.expenses,now,12);
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const SizedBox(height:12),
      const PitText('Garage spending',style:TextStyle(fontSize:19,fontWeight:FontWeight.bold,color:navy)),
      PitText(report.period,style:const TextStyle(color:mute)),
      for(final v in S.vehicles) ListTile(contentPadding:EdgeInsets.zero,
        title:PitText(v['name'],translate:false),subtitle:PitText(v['plate']),
        trailing:PitText(rs(Spending(AppState.copyRows(v['expenses']),now,12).total))),
      Dd('Vehicle for PDF',S.v['plate'],[for(final v in S.vehicles)v['plate'] as String],(x){
        S.sel=S.vehicles.indexWhere((v)=>v['plate']==x);S.upd();
      }),
      Btn('Export 12-month PDF',()=>annual(report),i:Icons.download_rounded),
    ]);
  }

  @override
  Widget build(BuildContext c)=>Pg('PitStop Premium',(){
    final plan=S.demoPlan;
    final active=S.premium;
    return [
      const Head('More room for the road.',''),
      Card2(g:grad,Column(children:[
        pic('premium',h:100),
        const FittedBox(child:PitText('Rs 499 / month',style:TextStyle(color:Colors.white,fontSize:34,fontWeight:FontWeight.w900))),
        Tag(active?'DEMO ACTIVE':'SAMPLE PRICE',teal),
        const SizedBox(height:8),
        const PitText('Simulation only. No charge or automatic renewal.',textAlign:TextAlign.center,style:TextStyle(color:Colors.white))
      ])),
      if(waiting) const LinearProgressIndicator(),
      if(!active) Btn('Try demo checkout',()=>updatePlan(false),i:Icons.bolt),
      if(plan!=null) Card2(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        PitText(active?'Demo receipt':plan.cancelled?'Demo cancelled':'Demo expired',style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:navy)),
        PitText(plan.reference),
        PitText("${plan.method} · Sample Rs 499 · Charged Rs 0"),
        PitText("Started ${fmt(plan.start)}"),
        if(active) PitText("Ends ${fmt(plan.end)} at ${TimeOfDay.fromDateTime(plan.end).format(c)}"),
      ])),
      if(active) benefits(),
      const PitText('Find your fit',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
      Card2(Table(children:[
        for(final row in const [
          ['Feature','Free','Premium'],
          ['Vehicles','Multiple','Multiple'],
          ['AI scans','Available','Available'],
          ['Reminders','Yes','Yes'],
          ['PDF history','1, 3, 6 mo','Also 12 mo'],
          ['Garage totals','Per vehicle','All vehicles']
        ]) TableRow(children:[for(final cell in row) Padding(padding:const EdgeInsets.symmetric(vertical:8,horizontal:3),
          child:PitText(cell,style:TextStyle(color:cell==row.last?navy:ink,fontWeight:row.first=='Feature'?FontWeight.bold:FontWeight.normal)))])
      ])),
      const PitText('Saved for this account on this device and browser address. AI provider limits still apply.',style:TextStyle(color:mute)),
      if(active) Btn('Cancel demo plan',()=>updatePlan(true),out:true)
    ];
  });
}

class _Checkout extends StatefulWidget{
  const _Checkout();
  @override
  State<_Checkout> createState()=>_CheckoutState();
}
class _CheckoutState extends State<_Checkout>{
  String method='Demo wallet';
  bool declined=false;
  @override
  Widget build(BuildContext c)=>Pg('Demo checkout',()=>[
    const Head('Review your plan','One month of PitStop Premium. No real payment details required.'),
    const Card2(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      PitText('Sample plan price    Rs 499'),
      Divider(),
      PitText('Amount charged    Rs 0',style:TextStyle(fontWeight:FontWeight.bold,fontSize:20,color:navy)),
      PitText('No automatic renewal.')
    ])),
    Dd('Test method',method,const ['Demo wallet','Demo card'],(x)=>setState((){method=x;declined=false;})),
    if(declined) const PitText('Test payment declined. Your plan is unchanged.',style:TextStyle(color:red)),
    Btn('Simulate success',()=>Navigator.pop(c,method),i:Icons.check_circle_outline),
    Btn('Simulate decline',()=>setState((){declined=true;}),out:true),
    TextButton(onPressed:()=>Navigator.pop(c),child:const PitText('Back to Premium'))
  ]);
}
