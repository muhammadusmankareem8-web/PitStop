import 'package:flutter_test/flutter_test.dart';
import '../lib/alerts.dart';
import '../lib/core.dart';

void main(){
  final today=DateTime(2026,12,24);
  test('date and mileage',(){
    final r=<String,dynamic>{'d':'26 Dec 2026','vaultId':'car'};
    expect(reminderStage(r,0,today),'Due in 2 days');
    r['notify']='1 day before';
    expect(reminderStage(r,0,today),isNull);
    r['odo']=60570;
    expect(reminderStage(r,60570,today),'Mileage reached');
  });
  test('monthly and end of month',(){
    final r=<String,dynamic>{'d':'31 Jan 2027','repeat':'Monthly','odo':60000};
    final next=completeReminder(r,today,60570)!;
    expect(next['d'],'28 Feb 2027');
    expect(next['odo'],isNull);
    expect(completeReminder(r,today,60570),isNull);
    expect(completeReminder(next,today,60570)!['d'],'31 Mar 2027');
  });
  test('two bill scans but one expense',(){
    final app=AppState();
    app.vehicles.add(<String,dynamic>{'km':60570});
    for(final id in ['a','b']){
      app.scans.add({'bill':true,'total':4500,'d':'22 Dec 2026','scanId':id});
    }
    app.expenses.add({'scanId':'a','a':4500});
    final item=notices(app,today).single;
    expect(item.detail,contains('2 scans · 1 saved'));
    item.mark();
    expect(notices(app,today).single.unread,isFalse);
    expect(app.expenses.length,1);
    expect(app.scans.length,2);
    app.notif=false;
    expect(notices(app,today),isEmpty);
  });
}
