import 'package:flutter_test/flutter_test.dart';
import 'package:pitstop1/contacts.dart';

void main(){
  test('Directory lookup is city-specific and independent of Overpass',(){
    expect(directory('Lahore').length,5);
    expect(directory('lahore').every((w)=>w['city']=='Lahore'),isTrue);
    expect(directory(null),isEmpty);
    expect(directory('Unknown'),isEmpty);
    expect(contacts.map((e)=>e['city']).toSet().length,21);
    for(final shop in contacts){
      expect(contactDirections(shop).queryParameters['destination_place_id'],shop['place']);
      expect(listingLabel(shop),contains('Saved contact'));
    }
  });
}
