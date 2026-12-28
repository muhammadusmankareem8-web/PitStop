import 'pit_preferences.dart';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'core.dart';
import 'vault_logic.dart';
import 'vault_native.dart' if (dart.library.js_interop) 'vault_web.dart';

class DocsScr extends StatelessWidget {
  const DocsScr({super.key});

  Future<void> change(BuildContext c, {VaultRow? old, bool remove=false}) async {
    if (S.owner==null || S.vehicles.isEmpty || S.busy || S.dirty) {
      toast(c,'Sign in, select a vehicle and finish syncing first.');
      return;
    }
    final vehicle=S.v;
    final uid=S.owner;
    VaultRow? next;
    if(remove){
      final yes=await showDialog<bool>(context:c,builder:(ctx)=>AlertDialog(
        title:const PitText('Delete document?'),
        content:PitText("Remove ${old!['n']}, its attachment and linked reminder?"),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:const PitText('Cancel')),
          TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const PitText('Delete',style:TextStyle(color:red)))
        ]));
      if(yes!=true) return;
    } else {
      next=await showDialog<VaultRow>(context:c,builder:(_)=>_Editor(old));
      if(next==null) return;
    }
    if(!c.mounted) return;
    if(S.owner!=uid || S.vehicles.isEmpty || !identical(vehicle,S.v) || S.busy || S.dirty) {
      toast(c,'Selection or sync changed. Please try again.');
      return;
    }
    final docs=[...S.docs];
    if(old==null){
      docs.add(next!);
    }else{
      final index=docs.indexOf(old);
      if(index<0) return;
      if(remove){docs.removeAt(index);}else{docs[index]=next!;}
    }
    final reminders=linkedReminders(S.reminders,old,next,vehicle['name'] as String);
    if(!remove && !fitsVehicle(vehicle,docs,reminders)){
      toast(c,'Vault full. Choose a smaller file or remove an old attachment.');
      return;
    }
    vehicle['docs']=docs;
    vehicle['reminders']=reminders;
    S.upd();
    await S.pending;
    if(!c.mounted || uid!=S.owner) return;
    if(S.issue!=null || S.dirty){
      toast(c,'Not synced. Tap the retry message above.');
      return;
    }
    toast(c,remove?'Document deleted.':'Document saved. Check Reminders for renewal.');
  }

  Future<void> preview(BuildContext c,VaultRow row) async {
    try {
      final bytes=base64Decode(row['data'] as String);
      if(fileKind(bytes)=='PDF'){
        await previewPdf(c,bytes);
      }else{
        await showDialog<void>(context:c,builder:(ctx)=>Dialog.fullscreen(
          child:Scaffold(appBar:AppBar(title:PitText(row['n'] as String,translate:false)),
            body:Center(child:InteractiveViewer(maxScale:8,child:Image.memory(bytes,
              errorBuilder:(_,__,___)=>const PitText('Cannot display image.')))))));
      }
    }catch(_){if(c.mounted) toast(c,'Preview failed. Please check the file.');}
  }

  Widget item(BuildContext c,VaultRow row){
    final left=daysLeft(parseDay(row['e'] as String),DateTime.now());
    final attached=row['data'] is String;
    return Card2(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[
        IBox(row['kind']=='PDF'?Icons.picture_as_pdf_rounded:Icons.description_rounded),
        const Spacer(),
        if(left<0) const Tag('Expired',red) else if(left<=30)
          Tag(left==0?'Expires today':'Expiring soon · ${left}d',amber)
        else const Tag('Valid',teal)
      ]),
      const SizedBox(height:10),
      PitText(row['n'] as String,translate:false,style:const TextStyle(fontSize:18,fontWeight:FontWeight.w800)),
      PitText("Expires ${row['e']}",style:const TextStyle(color:mute)),
      if(attached) PitText("${row['kind']} · ${(row['size']/1024).ceil()} KiB"),
      const Divider(),
      Wrap(children:[
        if(attached) TextButton(onPressed:()=>preview(c,row),child:const PitText('Preview')),
        TextButton(onPressed:()=>change(c,old:row),child:PitText(attached?'Edit / replace':'Edit / attach')),
        TextButton(onPressed:()=>change(c,old:row,remove:true),child:const PitText('Delete',style:TextStyle(color:red)))
      ])
    ]));
  }

  @override
  Widget build(BuildContext c)=>Pg('Documents Vault',()=>[
    const Head('Your documents, sorted.','Important paperwork. Never out of reach.'),
    if(S.vehicles.isEmpty) const PitText('Add a vehicle first.')
    else if(S.owner==null) const PitText('Sign in to use Documents Vault.')
    else ...[
      PitText("${S.v['name']} · ${(vaultBytes(S.docs)/1024).ceil()} / 480 KiB used",style:const TextStyle(color:mute)),
      Btn('Add document',()=>change(c),i:Icons.upload_rounded),
      const PitText('JPG, PNG or PDF · 400 KiB per file. Stored with your vehicle in Firestore.',style:TextStyle(color:mute)),
      const SizedBox(height:12),
      for(final row in S.docs) item(c,row),
      if(S.docs.isNotEmpty) Btn('View reminders',()=>go(c,'/reminders'),out:true)
    ]
  ]);
}

class _Editor extends StatefulWidget {
  final VaultRow? old;
  const _Editor(this.old);
  @override
  State<_Editor> createState()=>_EditorState();
}

class _EditorState extends State<_Editor> {
  late final VaultRow row={...?widget.old};
  late final name=TextEditingController(text:row['n'] as String?);
  bool loading=false;
  String? error;
  @override
  void dispose(){name.dispose();super.dispose();}

  Future<void> choose() async {
    setState((){loading=true;error=null;});
    try{
      const group=XTypeGroup(label:'Vehicle documents',extensions:['jpg','jpeg','png','pdf'],
        mimeTypes:['image/jpeg','image/png','application/pdf']);
      final file=await openFile(acceptedTypeGroups:[group]);
      if(file==null) return;
      if(await file.length()>fileLimit) throw const FormatException('File too large. Maximum 400 KiB.');
      final bytes=await file.readAsBytes();
      final kind=fileKind(bytes);
      if(kind!='PDF'){
        final codec=await ui.instantiateImageCodec(bytes,targetWidth:160,allowUpscaling:false);
        try{final frame=await codec.getNextFrame();frame.image.dispose();}finally{codec.dispose();}
      }
      if(!mounted) return;
      row.addAll({'data':base64Encode(bytes),'kind':kind,'size':bytes.length});
      if(name.text.trim().isEmpty) name.text=file.name.split('.').first;
    }on FormatException catch(e){error=e.message;}
    catch(_){error='Cannot open this file. Try a different photo or PDF.';}
    finally{if(mounted) setState((){loading=false;});}
  }

  Future<void> date() async {
    final today=DateTime.now();
    final value=await showDatePicker(context:context,initialDate:row['e']==null?today:parseDay(row['e']),
      firstDate:DateTime(1900),lastDate:DateTime(2200,12,31));
    if(value!=null && mounted) setState((){row['e']=fmt(value);});
  }

  void save(){
    final title=name.text.trim();
    if(title.isEmpty || title.length>80 || row['e']==null){
      setState((){error='Enter a name (1–80 characters) and choose expiry.';});
      return;
    }
    row['n']=title;
    row['vaultId']??=DateTime.now().microsecondsSinceEpoch.toString();
    Navigator.pop(context,row);
  }

  @override
  Widget build(BuildContext c)=>AlertDialog(
    title:PitText(widget.old==null?'Add document':'Edit document'),
    scrollable:true,
    content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
      TextField(controller:name,maxLength:80,decoration:const InputDecoration(labelText:'Document name',hintText:'Vehicle insurance')),
      TextButton.icon(onPressed:loading?null:date,icon:const Icon(Icons.calendar_month),
        label:PitText(row['e']??'Choose expiry')),
      OutlinedButton.icon(onPressed:loading?null:choose,icon:const Icon(Icons.upload_file),
        label:PitText(row['data']==null?'Choose file':'Replace file')),
      if(loading) const LinearProgressIndicator(),
      if(row['data']!=null) PitText("${row['kind']} · ${(row['size']/1024).ceil()} KiB")
      else const PitText('Optional · JPG, PNG or PDF up to 400 KiB'),
      const SizedBox(height:10),
      const PitText('Saving sets an in-app renewal reminder for the expiry date.',style:TextStyle(color:mute)),
      if(error!=null) PitText(error!,style:const TextStyle(color:red))
    ]),
    actions:[
      TextButton(onPressed:()=>Navigator.pop(c),child:const PitText('Cancel')),
      FilledButton(onPressed:loading?null:save,child:const PitText('Save'))
    ]);
}
