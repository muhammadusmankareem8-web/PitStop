import 'package:flutter_test/flutter_test.dart';
import 'package:pitstop1/core.dart';

void main() {
  test('Different vehicles have independent records and monthly totals', () {
    final state = AppState();
    expect(state.monthly, [0,0,0,0,0,0]);
    state.vehicles.addAll([{'id':'a'}, {'id':'b'}]);
    state.expenses.add({'d':fmt(DateTime.now()), 'a':3500, 'c':'Fuel'});
    state.expenses.add({'d':fmt(state.periods.first), 'a':100, 'c':'Fuel'});
    expect(state.cat('Fuel'),3500);
    expect(state.monthly.first,100);
    state.sel = 1;
    expect(state.total,0);
    state.reminders.add({'d':'9 Jan 2027','done':false});
    state.reminders.add({'d':'8 Jan 2027','done':true});
    expect(state.next?['d'],'9 Jan 2027');
    state.sel = 0;
    expect(state.next,isNull);
    expect(state.total,3500);
  });

  test('Guest session clears previous data', () async {
    final state = AppState();
    state.vehicles.add({'id':'previous'});
    await state.open(null);
    expect(state.vehicles,isEmpty);
    expect(state.owner,isNull);
  });
}
