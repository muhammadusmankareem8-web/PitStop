import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'pit_urdu.dart';

final pitPrefs=PitPrefs();
class PitPrefs extends ChangeNotifier {
  bool dark=false,urdu=false;
  static const key='pitstop.preferences.1';
  Future<void> load() async {
    try {
      final n=(await SharedPreferences.getInstance()).getInt(key)??0;
      dark=(n&1)!=0;
      urdu=(n&2)!=0;
    }catch(_){}
  }
  Future<void> change(BuildContext c,{bool? night,bool? rtl}) async {
    dark=night??dark;
    urdu=rtl??urdu;
    notifyListeners();
    try{
      final prefs=await SharedPreferences.getInstance();
      if(!await prefs.setInt(key,(dark?1:0)+(urdu?2:0))) throw StateError('storage');
    }catch(_){
      if(c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(localLabel(c,'Could not save preferences.'))));
    }
  }
}
bool nightMode(BuildContext c)=>Theme.of(c).brightness==Brightness.dark;
Color panelColor(BuildContext c)=>nightMode(c)?const Color(0xff162c43):Colors.white;
Color accentInk(BuildContext c)=>nightMode(c)?const Color(0xffb7e0ff):const Color(0xff0b2a4f);
ThemeData pitDark()=>ThemeData(
  brightness:Brightness.dark,useMaterial3:true,
  colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xff14c8b0),brightness:Brightness.dark,
    primary:const Color(0xff6fe3d2),surface:const Color(0xff162c43)),
  scaffoldBackgroundColor:const Color(0xff091726),
  inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:const Color(0xff1b344d),
    border:OutlineInputBorder(borderSide:BorderSide.none,borderRadius:BorderRadius.circular(16))),
);

String localLabel(BuildContext c,String value){
  if(Localizations.localeOf(c).languageCode!='ur') return value;
  if(urduLabels.containsKey(value)) return urduLabels[value]!;
  if(value.startsWith('Good morning, ')) return 'السلام علیکم، ${value.substring(14)}';
  if(value.startsWith('Welcome, ')) return 'خوش آمدید، ${value.substring(9)}';
  if(value.startsWith('Due in ') && value.endsWith(' days')) return '${value.split(' ')[2]} دن باقی';
  if(value.startsWith('Date: ')) return 'تاریخ · ${value.substring(6)}';
  return value;
}

class PitText extends StatelessWidget {
  static final palette=<Color,Color>{
        Color(0xff0b2a4f):Color(0xffc9e7ff),Color(0xff16233b):Color(0xffeef7ff),
        Color(0xff6b7a90):Color(0xffb6c9dc),Color(0xffef4b5f):Color(0xffff899a),
        Color(0xff1b6bb5):Color(0xff9dd4ff)
      };

  final String data;
  final bool translate;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  const PitText(this.data,{super.key,this.translate=true,this.style,this.textAlign,this.maxLines,this.overflow,this.softWrap});
  @override
  Widget build(BuildContext c){
    var s=style;
    if(nightMode(c)){
      final color=s?.color??DefaultTextStyle.of(c).style.color;
      if(palette.containsKey(color)) s=(s??const TextStyle()).copyWith(color:palette[color]);
    }
    final label=translate?localLabel(c,data):data;
    if(label!=data && (s?.height??2)<1.35) s=s?.copyWith(height:1.4);
    return Text(label,style:s,textAlign:textAlign,maxLines:maxLines,overflow:overflow,softWrap:softWrap);
  }
}
class PreferenceRow extends StatelessWidget {
  final bool language;
  const PreferenceRow({super.key,required this.language});
  @override
  Widget build(BuildContext c)=>ListenableBuilder(listenable:pitPrefs,builder:(ctx,_){
    if(language) return ListTile(
      contentPadding:EdgeInsets.zero,leading:const Icon(Icons.language),
      title:const PitText('Language'),
      trailing:DropdownButton<String>(
        value:pitPrefs.urdu?'ur':'en',
        items:const [DropdownMenuItem(value:'en',child:Text('English')),DropdownMenuItem(value:'ur',child:Text('اردو'))],
        onChanged:(v){if(v!=null) pitPrefs.change(c,rtl:v=='ur');}));
    return SwitchListTile(contentPadding:EdgeInsets.zero,secondary:const Icon(Icons.dark_mode),
      title:const PitText('Dark mode'),value:pitPrefs.dark,onChanged:(v)=>pitPrefs.change(c,night:v));
  });
}
void pitInfo(BuildContext c,String title){
  final privacy=title=='Privacy';
  showDialog<void>(context:c,builder:(ctx)=>AlertDialog(title:PitText(title),
    content:SingleChildScrollView(child:PitText(privacy?
      'Your vehicle records and attachments are stored in Firestore. Scans can send images to Gemini. Hide personal details first. Map searches share an approximate location. Preferences are saved on this device.':
      'Choose a vehicle in My Garage. Use Reminders for service dates and Expenses for reports. For AI scans, start the PitStop backend on port 8000. If syncing fails, retry before logging out.')),
    actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const PitText('Close'))]));
}
