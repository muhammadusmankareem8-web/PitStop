import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'core.dart' show rs;
import 'report_data.dart';

String printable(Object? raw){
  final s=(raw??'').toString().replaceAll(RegExp(r'[^ -~]'),'?');
  return s.length>48?'${s.substring(0,45)}...':s;
}

Future<Uint8List> expensePdf(Spending r,String vehicle) async {
  final doc=pw.Document(title:'PitStop expenses - ${r.period}');
  const navy=PdfColor.fromInt(0xff0b2a4f);
  const tint=PdfColor.fromInt(0xffedf5fb);
  pw.Widget table(List<String> headers,List<List<String>> data)=>pw.TableHelper.fromTextArray(
    headers:headers,data:data,border:null,headerDecoration:const pw.BoxDecoration(color:navy),
    oddRowDecoration:const pw.BoxDecoration(color:tint),
    headerStyle:pw.TextStyle(color:PdfColors.white,fontWeight:pw.FontWeight.bold,fontSize:10),
    cellStyle:const pw.TextStyle(fontSize:10),
    cellPadding:const pw.EdgeInsets.all(7),
    cellAlignments:{headers.length-1:pw.Alignment.centerRight});
  pw.Widget heading(String s)=>pw.Padding(padding:const pw.EdgeInsets.only(top:16,bottom:7),
    child:pw.Text(s,style:pw.TextStyle(color:navy,fontSize:13,fontWeight:pw.FontWeight.bold)));
  doc.addPage(pw.MultiPage(pageFormat:PdfPageFormat.a4,margin:const pw.EdgeInsets.all(36),maxPages:500,
    header:(c)=>pw.Container(padding:const pw.EdgeInsets.only(bottom:12),child:pw.Row(
      mainAxisAlignment:pw.MainAxisAlignment.spaceBetween,children:[
        pw.Text('PitStop.',style:pw.TextStyle(color:navy,fontWeight:pw.FontWeight.bold,fontSize:21)),
        pw.Text('EXPENSES    /    ${r.period}') ])),
    footer:(c)=>pw.Padding(padding:const pw.EdgeInsets.only(top:8),child:pw.Text(
      'PKR    /    ${printable(vehicle)}                                      Page ${c.pageNumber} of ${c.pagesCount}',
      style:const pw.TextStyle(fontSize:9,color:navy))),
    build:(c)=>[
      pw.Container(color:tint,padding:const pw.EdgeInsets.all(14),width:double.infinity,
        child:pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[
          pw.Text(printable(vehicle)),
          pw.SizedBox(height:6),
          pw.Text(rs(r.total),style:pw.TextStyle(fontSize:24,color:navy,fontWeight:pw.FontWeight.bold)),
          pw.Text('${r.rows.length} entries   /   ${rs(r.average)} per month   /   ${r.litres.toStringAsFixed(2)} L recorded')
        ])),
      heading('Category totals'),
      table(['Category','Share','Amount'],[for(final e in r.categories.entries)
        [e.key,r.total==0?'0%':'${(100*e.value/r.total).toStringAsFixed(1)}%',rs(e.value)]]),
      heading('Monthly spending'),
      table(['Month','Amount'],[for(var i=0;i<r.months.length;i++)[r.label(r.months[i]),rs(r.values[i])]]),
      heading('Expense history'),
      if(r.skipped>0) pw.Text('${r.skipped} invalid vehicle entries excluded.'),
      if(r.rows.isEmpty) pw.Text('No expenses in this period.') else
        table(['Date','Category','Description','Amount'],[for(final row in r.rows)
          [printable(row['d']),row['c'] as String,printable(row['n']),rs(row['a'])]])
    ]));
  return doc.save();
}
