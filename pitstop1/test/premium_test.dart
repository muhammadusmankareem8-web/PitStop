import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../lib/premium.dart';
import '../lib/premium_plan.dart';
import '../lib/report_data.dart';
import '../lib/report_pdf.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('calendar month and exact expiry',(){
    expect(const PremiumScr(),isA<PremiumScr>());
    final plan=DemoPlan(DateTime(2026,1,31,9),'Demo wallet');
    expect(plan.end,DateTime(2026,2,28,9));
    expect(plan.active(plan.start),isTrue);
    expect(plan.active(plan.end),isFalse);
    expect(plan.cancel().active(plan.start),isFalse);
  });
  test('isolated account storage and cancellation',() async {
    SharedPreferences.setMockInitialValues({});
    final plan=DemoPlan(DateTime(2026,12,24),'Demo card');
    await plan.save('alice');
    expect(await DemoPlan.load('bob'),isNull);
    expect(await DemoPlan.load(null),isNull);
    expect((await DemoPlan.load('alice'))!.end,DateTime(2027,1,24));
    await plan.cancel().save('alice');
    expect((await DemoPlan.load('alice'))!.cancelled,isTrue);
  });
  test('12 month export',() async {
    final r=Spending([
      {'a':5000,'c':'Fuel','d':'22 Dec 2026','n':'Petrol'},
      {'a':4500,'c':'Maintenance','d':'22 Dec 2026','n':'Bill'},
      {'a':100,'c':'Other','d':'22 Dec 2025','n':'Old'}
    ],DateTime(2026,12),12);
    expect(r.total,9500);
    expect(r.values.length,12);
    expect((await expensePdf(r,'Honda')).length,greaterThan(1000));
  });
}
