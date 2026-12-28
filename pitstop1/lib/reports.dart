import 'pit_preferences.dart';
import 'package:flutter/material.dart';
import 'core.dart';
import 'report_data.dart';
import 'report_pdf.dart';
import 'report_mobile.dart' if (dart.library.js_interop) 'report_web.dart';

class ReportsScr extends StatefulWidget {
  const ReportsScr({super.key});
  @override
  State<ReportsScr> createState()=>_Reports();
}
class _Reports extends State<ReportsScr>{
  static const ranges={'This month':1,'Last 3 months':3,'Last 6 months':6};
  String period='This month';
  bool exporting=false;
  Future<void> export(Spending r) async {
    if(exporting) return;
    if(S.busy || S.dirty){toast(context,'Wait for sync or retry the last save.');return;}
    setState((){exporting=true;});
    final id=S.v['id'],owner=S.owner;
    final vehicle="${S.v['name']} / ${S.v['plate']}";
    try{
      final bytes=await expensePdf(r,vehicle);
      if(!mounted || S.owner!=owner || S.vehicles.isEmpty || S.v['id']!=id) return;
      await deliver(bytes,'PitStop-${r.period.replaceAll(" ","-")}.pdf');
    }catch(e){
      if(mounted) toast(context,'PDF export failed (${e.runtimeType}). Please retry.');
    }finally{if(mounted) setState((){exporting=false;});}
  }

  @override
  Widget build(BuildContext c)=>Pg('Reports & Insights',(){
    if(S.vehicles.isEmpty) return [const PitText('Add a vehicle first.')];
    final r=Spending(S.expenses,DateTime.now(),ranges[period]!);
    return [
      Head('The bigger picture.',"${S.v['name']} · ${r.period}"),
      Dd('Period',period,ranges.keys.toList(),(v)=>setState((){period=v;})),
      Dd('Vehicle',S.v['plate'],[for(final v in S.vehicles)v['plate'] as String],(x){
        S.sel=S.vehicles.indexWhere((v)=>v['plate']==x);S.upd();
      }),
      Card2(g:grad,Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        PitText('${r.rows.length} expenses · ${r.period}',style:const TextStyle(color:Colors.white70)),
        PitText(rs(r.total),style:const TextStyle(fontSize:30,fontWeight:FontWeight.w900,color:Colors.white)),
        PitText('Average · ${rs(r.average)} / month',style:const TextStyle(color:Colors.white)),
        if(r.litres>0) PitText('Fuel recorded · ${r.litres.toStringAsFixed(2)} L',style:const TextStyle(color:Colors.white))
      ])),
      if(r.skipped>0) PitText('${r.skipped} invalid vehicle entries excluded.'),
      Btn(exporting?'Preparing PDF…':'Export PDF',()=>export(r),i:Icons.download_rounded),
      if(r.months.length>1) Card2(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const PitText('Monthly spending · PKR',style:TextStyle(fontWeight:FontWeight.w800)),
        Bars(r.values,[for(final d in r.months) mo[d.month-1]]),
        for(var i=0;i<r.months.length;i++) Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,
          children:[PitText(r.label(r.months[i])),PitText(rs(r.values[i]))])
      ])),
      const SizedBox(height:12),
      const PitText('Category breakdown',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800,color:navy)),
      for(final e in r.categories.entries) Card2(Column(children:[
        Row(children:[PitText(e.key),const Spacer(),PitText(rs(e.value),style:const TextStyle(fontWeight:FontWeight.bold))]),
        const SizedBox(height:8),
        LinearProgressIndicator(value:r.total==0?0.0:e.value/r.total,minHeight:9,color:teal,backgroundColor:sky)
      ])),
      if(r.rows.isEmpty)const PitText('No expenses in this period.'),
      for(final e in r.rows.take(10))ListTile(contentPadding:EdgeInsets.zero,
        title:PitText(e['n']??e['c']),subtitle:PitText("${e['d']} · ${e['c']}"),trailing:PitText(rs(e['a']))),
      if(r.rows.length>10) const PitText('Showing the latest 10 entries. Export PDF for the full list.')
    ];
  });
}
