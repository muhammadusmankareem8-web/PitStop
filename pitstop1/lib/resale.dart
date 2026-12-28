import 'pit_preferences.dart';
import 'package:flutter/material.dart';
import 'core.dart';
import 'resale_logic.dart';

class ResaleScr extends StatefulWidget {
  const ResaleScr({super.key});
  @override
  State<ResaleScr> createState()=>_ResaleState();
}

class _ResaleState extends State<ResaleScr> {
  final year=TextEditingController(), km=TextEditingController(), price=TextEditingController(),
      refYear=TextEditingController(), refKm=TextEditingController(), notes=TextEditingController();
  String condition='Good';
  Map<String,dynamic>? result;
  String? vehicleId;
  bool saving=false;
  List<TextEditingController> get fields=>[year,km,price,refYear,refKm,notes];

  @override
  void initState(){
    super.initState();
    if(S.vehicles.isNotEmpty){
      vehicleId=S.v['id'];
      year.text=refYear.text=S.v['year'].toString();
      km.text=S.v['km'].toString();
      final last=S.v['resaleEstimate'];
      if(last is Map){
        price.text=last['price'].toString();
        refYear.text=last['refYear'].toString();
        refKm.text=last['refKm'].toString();
        notes.text=last['notes']??'';
        if(conditions.containsKey(last['condition'])) condition=last['condition'];
      }
    }
    for(final f in fields){f.addListener(invalidate);}
  }
  void invalidate(){if(result!=null) setState((){result=null;});}
  @override
  void dispose(){for(final f in fields){f.dispose();} super.dispose();}

  void calculate(){
    FocusScope.of(context).unfocus();
    try{
      if(notes.text.length>300) throw const FormatException('Keep notes within 300 characters.');
      final now=DateTime.now();
      final value=estimateResale(now:now.year,bike:S.v['type']=='Motorcycle',year:year.text,
        mileage:km.text,price:price.text,refYear:refYear.text,refKm:refKm.text,condition:condition);
      setState((){result={...value,'date':fmt(now),'notes':notes.text.trim()};});
    }on FormatException catch(e){toast(context,e.message);}
  }

  Future<void> save() async {
    if(saving || result==null) return;
    if(S.busy || S.dirty){toast(context,'Finish syncing first.');return;}
    if(S.owner==null || S.vehicles.isEmpty || S.v['id']!=vehicleId) return;
    setState((){saving=true;});
    S.v['resaleEstimate']=result;
    S.upd();
    await S.pending;
    if(!mounted) return;
    setState((){saving=false;});
    toast(context,S.issue!=null || S.dirty?'Not synced. Tap retry above.':'Latest estimate saved.');
  }

  String percent(num factor){
    final v=(factor-1)*100;
    return "${v>0?'+':''}${v.toStringAsFixed(1)}%";
  }

  @override
  Widget build(BuildContext c)=>Pg('Resale Estimator',(){
    if(S.vehicles.isEmpty || S.v['id']!=vehicleId) return [const PitText('Select a vehicle and reopen Resale Estimator.')];
    final last=S.v['resaleEstimate'];
    final r=result;
    final bike=S.v['type']=='Motorcycle';
    return [
      Head('What’s your vehicle worth?',"${S.v['name']} · ${S.v['type']} · PKR"),
      if(last is Map && r==null && !S.dirty && !S.busy)
        Card2(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          PitText("Last saved · ${last['date']}",style:const TextStyle(color:mute)),
          PitText("${rs(last['low'])} – ${rs(last['high'])}",style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:navy)),
          PitText("${last['year']} · ${last['km']} km · ${last['condition']}")
        ])),
      Fld('Model year *',c:year,k:TextInputType.number),
      Fld('Mileage (km) *',c:km,k:TextInputType.number),
      Dd('Condition',condition,conditions.keys.toList(),(v)=>setState((){condition=v;result=null;})),
      const PitText('Comparable listing',style:TextStyle(fontSize:19,fontWeight:FontWeight.w800,color:navy)),
      const Padding(padding:EdgeInsets.symmetric(vertical:10),child:PitText('Use a recent asking price for the same model and variant in good condition in your city. Prices are entered manually.',style:TextStyle(color:mute))),
      Fld('Asking price (PKR) *',c:price,k:TextInputType.number),
      Fld('Listing model year *',c:refYear,k:TextInputType.number),
      Fld('Listing mileage (km) *',c:refKm,k:TextInputType.number),
      Fld('Notes (optional, excluded from calculation)',c:notes,lines:2,h:'Service history or listing source'),
      Btn('Get Estimate',calculate,i:Icons.calculate_rounded),
      if(r!=null)...[
        Card2(g:tealGrad,Column(children:[
          const PitText('Estimated resale range',style:TextStyle(color:Colors.white)),
          FittedBox(fit:BoxFit.scaleDown,child:PitText("${rs(r['low'])} – ${rs(r['high'])}",style:const TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.w900))),
          PitText("Midpoint · ${rs(r['mid'])}",style:const TextStyle(color:Colors.white))
        ])),
        PitText("Model year ${percent(r['ageFactor'])}  ·  Mileage ${percent(r['kmFactor'])}  ·  Condition ${percent(r['conditionFactor'])}"),
        if(S.owner!=null) Btn(saving?'Saving…':'Save latest estimate',save,i:Icons.save_outlined),
      ],
      ExpansionTile(title:const PitText('How this estimate works'),children:[
        PitText("Illustrative formula only. Starting from the asking price, each older model year reduces value by ${bike?10:7}%. Newer years reverse this adjustment. Each extra ${bike?'5,000':'10,000'} km subtracts 2%, lower mileage adds 2%, capped at ±20%. Excellent adds 5%, Good is unchanged, Fair subtracts 12% and Poor subtracts 30%. Factors multiply. The ±8% range is illustrative, not a statistical confidence interval. Saving replaces this vehicle’s last estimate.",style:const TextStyle(color:mute))
      ]),
      const PitText('For comparison only. No live market feed or inspection.',style:TextStyle(color:mute))
    ];
  });
}
