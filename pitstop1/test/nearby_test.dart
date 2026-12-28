import 'package:flutter_test/flutter_test.dart';
import 'package:pitstop1/nearby.dart';

void main() {
  test('Workshop results filter, deduplicate and sort by distance',(){
    final car={'type':'node','id':1,'lat':30.68,'lon':73.11,'tags':{'name':'Test car','shop':'car_repair','phone':'+92 300 1234567'}};
    final results=readPlaces([car,car,{'type':'way','id':2,'center':{'lat':30.6682,'lon':73.1114},'tags':{'shop':'motorcycle_repair'}},
      {'type':'node','id':3,'lat':34,'lon':72,'tags':{}},{}],defaultPoint);
    expect(results.length,2);
    expect(results.first['v'],'Motorcycle');
    expect(results.last['phone'],'+923001234567');
    expect(directions(results.first['point']).queryParameters['destination'],'30.6682,73.1114');
  });
}
