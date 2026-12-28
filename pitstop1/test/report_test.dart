import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import '../lib/report_data.dart';
import '../lib/report_pdf.dart';
import '../lib/reports.dart';

void main(){
  final rows=<Map<String,dynamic>>[
    {'d':'20 Dec 2026','c':'Fuel','n':'Petrol','a':5000,'litres':20},
    {'d':'22 Dec 2026','c':'Maintenance','n':'Scanned bill','a':4500},
    {'d':'12 Nov 2026','c':'Other','n':'Parking','a':100},
    {'d':'22 Dec 2025','c':'Fuel','a':200},
    {'d':'10 Feb 2027','c':'Other','a':300},
  ];
  test('Honda example and PDF',() async {
    expect(const ReportsScr(),isA<ReportsScr>());
    final r=Spending(rows,DateTime(2026,12,24),1);
    expect(r.total,9500);
    expect(r.categories,{'Fuel':5000,'Maintenance':4500,'Other':0});
    expect(r.litres,20);
    final bytes=await expensePdf(r,'Honda 2022');
    expect(ascii.decode(bytes.take(5).toList()),'%PDF-');
    expect(latin1.decode(bytes).contains('%%EOF'),isTrue);
  });
  test('rolling periods across years and zero months',(){
    final r=Spending(rows,DateTime(2027,1),3);
    expect(r.values,[100,9500,0]);
    expect(r.average,3200);
    expect(r.categories['Other'],100);
    expect(Spending([],DateTime(2027,1),6).total,0);
  });
  test('multi-page PDF',() async {
    final r=Spending(List.generate(100,(i)=>rows[i%2]),DateTime(2026,12),6);
    expect(r.rows.length,100);
    expect((await expensePdf(r,'Test vehicle')).length,greaterThan(1000));
  });
}
