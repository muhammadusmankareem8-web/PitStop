import 'package:flutter_test/flutter_test.dart';
import '../lib/resale.dart';
import '../lib/resale_logic.dart';

void main(){
  Map calc({String year='2022',String km='60000',String condition='Good',bool bike=false}) =>
    estimateResale(now:2026,bike:bike,year:year,mileage:km,price:'1,000,000',
      refYear:'2022',refKm:'60000',condition:condition);
  test('baseline',(){
    expect(const ResaleScr(),isA<ResaleScr>());
    expect(calc()['mid'],1000000);
    expect(calc()['low'],920000);
    expect(calc()['high'],1080000);
  });
  test('year, mileage and condition',(){
    expect(calc(year:'2021')['mid'],930000);
    expect(calc(year:'2021',bike:true)['mid'],900000);
    expect(calc(km:'70000')['mid'],980000);
    expect(calc(condition:'Fair')['mid'],880000);
  });
  test('invalid inputs',(){
    expect(()=>calc(year:'2027'),throwsFormatException);
    expect(()=>calc(km:'-1'),throwsFormatException);
    expect(()=>calc(year:'2000'),throwsFormatException);
    expect(()=>readValue('','price',100,999999),throwsFormatException);
  });
}
