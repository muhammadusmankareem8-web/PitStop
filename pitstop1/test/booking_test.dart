import 'package:flutter_test/flutter_test.dart';
import '../lib/booking.dart';
import '../lib/booking_logic.dart';
void main(){
  test('screens and phone formatting',(){
    expect(const BookScr(),isA<BookScr>());
    expect(const BookingsScr(),isA<BookingsScr>());
    expect(mobileNumber('0300-0000000'),'923000000000');
    expect(mobileNumber('+92 300 0000000'),'923000000000');
    expect(mobileNumber('042 12345678'),isNull);
    expect(mobileNumber(''),isNull);
  });
  test('booking conflict and privacy',(){
    final b={'w':'Demo','s':'Oil change','notes':'PRIVATE','plate':'SECRET','d':'25 Dec 2026','t':'10:00 AM','st':'Upcoming'};
    expect(occupied([b],'25 Dec 2026','10:00 AM',null),isTrue);
    expect(occupied([b],'25 Dec 2026','10:00 AM',b),isFalse);
    expect(bookingText(b),isNot(contains('PRIVATE')));
    expect(bookingText(b),isNot(contains('SECRET')));
    b['st']='Cancelled';
    expect(occupied([b],'25 Dec 2026','10:00 AM',null),isFalse);
    expect(timeLabel(DateTime.utc(2026,12,25,12,5)),'12:05 PM');
  });
}
