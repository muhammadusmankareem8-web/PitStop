import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> previewPdf(BuildContext context, Uint8List bytes) async {
  const reader = MethodChannel('pitstop/document');
  var index = 0;
  Future<Map?> load() => reader.invokeMapMethod<String,dynamic>('render',{'data':bytes,'index':index});
  var page = load();
  await showDialog<void>(context: context,builder:(c)=>StatefulBuilder(builder:(ctx,update) =>
    Dialog(child: Column(children:[
      Align(alignment:Alignment.centerRight,child:CloseButton(onPressed:()=>Navigator.pop(ctx))),
      Expanded(child:FutureBuilder<Map?>(future:page,builder:(_,s){
        if(s.hasError) return const Center(child:Text('Cannot open this PDF. Try an unlocked PDF on Android or Chrome.'));
        if(s.connectionState!=ConnectionState.done || s.data==null) return const Center(child:CircularProgressIndicator());
        final count=s.data!['count'] as int;
        void move(int delta)=>update((){index+=delta; page=load();});
        return Column(children:[
          Expanded(child:InteractiveViewer(maxScale:6,child:Image.memory(s.data!['png'] as Uint8List))),
          Row(mainAxisAlignment:MainAxisAlignment.center,children:[
            IconButton(onPressed:index>0?()=>move(-1):null,icon:const Icon(Icons.chevron_left)),
            Text('${index+1} / $count'),
            IconButton(onPressed:index+1<count?()=>move(1):null,icon:const Icon(Icons.chevron_right))
          ])
        ]);
      }))
    ]))));
}
