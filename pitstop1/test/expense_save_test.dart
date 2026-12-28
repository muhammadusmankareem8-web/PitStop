import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitstop1/core.dart';

class TestState extends AppState {
  bool fail = false;
  @override
  Future<void> flush() async {
    issue = fail ? 'permission-denied' : null;
    dirty = fail;
    busy = false;
    notifyListeners();
  }
}

void main() {
  test('Reloaded vehicle accepts a manual expense and scanned bill once', () async {
    final state = TestState()..owner = 'test';
    final today = fmt(DateTime.now());
    state.vehicles.add(<String,dynamic>{'id':'car','expenses':AppState.copyRows([])});
    final bill = <String,dynamic>{'expenseId':'bill-A','scanId':'A','c':'Maintenance','d':today,'a':4500,'n':'Scanned bill'};
    final manual = <String,dynamic>{'expenseId':'m1','c':'Fuel','d':today,'a':3000,'n':'PSO'};
    await state.saveExpense(bill);
    await state.saveExpense(manual);
    final copy = jsonDecode(jsonEncode(state.v)) as Map<String,dynamic>;
    copy['expenses'] = AppState.copyRows(copy['expenses']);
    state.vehicles[0] = copy;
    await state.saveExpense(bill);
    expect(state.expenses.length,2);
    expect(state.total,7500);
    expect(state.cat('Maintenance'),4500);
    expect(state.cat('Fuel'),3000);
    state.fail = true;
    final extra = <String,dynamic>{...manual,'expenseId':'m2','a':100};
    await expectLater(state.saveExpense(extra),throwsStateError);
    state.fail = false;
    await state.saveExpense(extra);
    expect(state.total,7600);
    expect(state.expenses.length,3);
  });
}
