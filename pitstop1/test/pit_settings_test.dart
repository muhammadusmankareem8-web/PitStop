import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../lib/pit_preferences.dart';
import '../lib/screens.dart' show chips;
import '../lib/main.dart' show PitStopApp;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Dark palette and filter chips',(tester) async {
    await tester.pumpWidget(MaterialApp(theme:pitDark(),home:Scaffold(body:Column(children:[
      const PitText('Title',style:TextStyle(color:Color(0xff0b2a4f))),
      chips(['All','Fuel'],'All',(_){}),
    ]))));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.text('Title')).style?.color,const Color(0xffc9e7ff));
    expect(find.byType(ChoiceChip),findsNWidgets(2));
    expect(tester.takeException(),isNull);
  });
  testWidgets('Urdu, dark theme, saved values and return to English',(tester) async {
    SharedPreferences.setMockInitialValues({});
    expect(const PitStopApp(),isA<PitStopApp>());
    await tester.pumpWidget(ListenableBuilder(listenable:pitPrefs,builder:(_,__)=>MaterialApp(
      localizationsDelegates:GlobalMaterialLocalizations.delegates,
      supportedLocales:const [Locale('en'),Locale('ur')],
      locale:Locale(pitPrefs.urdu?'ur':'en'),
      darkTheme:pitDark(),themeMode:pitPrefs.dark?ThemeMode.dark:ThemeMode.light,
      home:const Scaffold(body:Column(children:[PitText('Settings'),PreferenceRow(language:true),PreferenceRow(language:false)]))
    )));
    await tester.pumpAndSettle();
    expect(find.text('Settings'),findsOneWidget);
    await tester.tap(find.text('Dark mode'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.text('Settings'))).brightness,Brightness.dark);
    await tester.tap(find.text('English').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('اردو').last);
    await tester.pumpAndSettle();
    final ctx=tester.element(find.text('ترتیبات'));
    expect(Theme.of(ctx).brightness,Brightness.dark);
    expect(Directionality.of(ctx),TextDirection.rtl);
    final copy=PitPrefs();
    await copy.load();
    expect(copy.dark && copy.urdu,isTrue);
    await pitPrefs.change(ctx,night:false,rtl:false);
    await tester.pumpAndSettle();
    expect(find.text('Settings'),findsOneWidget);
  });
}
