import 'pit_preferences.dart';
export 'premium.dart' show PremiumScr;
import 'alerts.dart' show notices;
export 'alerts.dart' show RemindersScr, NotifScr;
export 'reports.dart' show ReportsScr;
export 'booking.dart' show BookScr, BookingsScr;
export 'resale.dart' show ResaleScr;
export 'vault.dart' show DocsScr;
import 'contacts.dart';
import 'pk_places.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'nearby.dart';
import 'dart:async' show TimeoutException;
import 'ai.dart';
import 'vehicle_photo.dart' if (dart.library.js_interop) 'vehicle_photo_web.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter/material.dart';
import 'core.dart';

Widget row2(Widget a, Widget b) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)]);
Widget lbl(String t) => Padding(padding: const EdgeInsets.only(top: 6, bottom: 10), child: PitText(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: navy)));
Widget chips(List<String> o, String v, ValueChanged<String> f) => Padding(
  padding: const EdgeInsets.only(bottom: 14),
  child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
    for (final x in o) Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: PitText(x), selected: v == x, onSelected: (_) => f(x), selectedColor: navy, labelStyle: TextStyle(color: v == x ? Colors.white : null, fontWeight: FontWeight.w700), showCheckmark: false)),
  ])),
);
Future<String?> pickDate(BuildContext c) async {
  final d = await showDatePicker(context: c, firstDate: DateTime(2020), lastDate: DateTime(2035), initialDate: DateTime.now());
  return d == null ? null : fmt(d);
}

// ---------------- B. GARAGE ----------------
class HomeScr extends StatelessWidget {
  const HomeScr({super.key});
  @override
  Widget build(BuildContext c) => Pg('', nav: true, () {
    final v = S.v;
    final tools = [
      [Icons.warning_amber_rounded, 'Warning light', '/warning', amber], [Icons.receipt_long_rounded, 'Scan a bill', '/bill', teal],
      [Icons.smart_toy_rounded, 'AI Chat', '/chat', navy], [Icons.alarm_rounded, 'Reminders', '/reminders', red],
      [Icons.account_balance_wallet_rounded, 'Expenses', '/expenses', navy], [Icons.event_note_rounded, 'Bookings', '/bookings', teal],
    ];
    return [
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PitText('Good morning, ${S.user} 👋', style: const TextStyle(color: mute)),
          const PitText('PitStop.', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: navy)),
        ])),
        IconButton.filled(onPressed: () => go(c, '/notifications'), icon: Badge(isLabelVisible:notices(S,DateTime.now()).any((item)=>item.unread),child:const Icon(Icons.notifications_none_rounded)), style: IconButton.styleFrom(backgroundColor: panelColor(c), foregroundColor: accentInk(c))),
      ]),
      const SizedBox(height: 14),
      SizedBox(height: 40, child: ListView(scrollDirection: Axis.horizontal, children: [
        for (var i = 0; i < S.vehicles.length; i++)
          Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: PitText(S.vehicles[i]['name'],translate:false), selected: S.sel == i, onSelected: (_) { S.sel = i; S.upd(); })),
      ])),
      const SizedBox(height: 12),
      Card2(g: grad, onTap: () => go(c, '/overview'), Column(children: [
        vPic(v, h: 125),
        PitText(v['name'],translate:false, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
        PitText('${v['year']} · ${v['fuel']} · ${v['plate']}', style: const TextStyle(color: Colors.white70)),
      ])),
      row2(Card2(color: navy, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.speed, color: teal), PitText('${v['km']} km', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)), const PitText('Odometer', style: TextStyle(color: Colors.white70))])),
          Card2(color: sky, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.event, color: accentInk(c)), PitText(S.next?['d'] ?? 'None', style: TextStyle(color: navy, fontSize: 22, fontWeight: FontWeight.w900)), const PitText('Next reminder', style: TextStyle(color: mute))]))),
      lbl('Quick tools'),
      GridView.count(crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .95, children: [
        for (final t in tools)
          GestureDetector(onTap: () => go(c, t[2] as String), child: Container(
            decoration: BoxDecoration(color: panelColor(c), borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: navy.withOpacity(.07), blurRadius: 14, offset: const Offset(0, 6))]),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [IBox(t[0] as IconData, c: t[3] as Color), const SizedBox(height: 8), PitText(t[1] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: ink))]),
          )),
      ]),
      const SizedBox(height: 14),
      Card2(color: const Color(0xFFFFF1E0), onTap: () => go(c, '/reminders'), Row(children: [IBox(Icons.build_rounded, c: amber), SizedBox(width: 12), Expanded(child: PitText(S.next == null ? 'Add a reminder' : "${S.next!['t']} · ${S.next!['d']}" , style: TextStyle(fontWeight: FontWeight.w700, color: ink))), Icon(Icons.chevron_right)])),
      Btn('Find a Mechanic', () => go(c, '/map'), i: Icons.location_on_rounded),
    ];
  });
}

class GarageScr extends StatelessWidget {
  final bool tab;
  const GarageScr({super.key, this.tab = false});
  @override
  Widget build(BuildContext c) => Pg('My Garage', nav: tab, fab: tab ? null : null, () => [
    Head('My garage', 'Two wheels or four. All in one place.'),
    for (var i = 0; i < S.vehicles.length; i++) Builder(builder: (_) {
      final v = S.vehicles[i];
      final selected = S.sel == i;
      return Card2(onTap: () { S.sel = i; S.upd(); go(c, '/overview'); }, Column(children: [
        Container(height: 120, decoration: BoxDecoration(gradient: i == 0 ? grad : tealGrad, borderRadius: BorderRadius.circular(18)), child: Center(child: vPic(v, h: 108))),
        const SizedBox(height: 12),
        Row(children: [Expanded(child: PitText(v['name'],translate:false, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: navy))), if (selected) const Tag('SELECTED', teal)]),
        Row(children: [PitText('${v['year']} · ${v['fuel']} · ${v['km']} km', style: const TextStyle(color: mute)), const Spacer(), if (i == 0) const Tag('Service in 6 days', amber)]),
      ]));
    }),
    Btn('Add Vehicle', () => go(c, '/addvehicle'), i: Icons.add_rounded),
    Btn('Documents Vault', () => go(c, '/docs'), out: true, i: Icons.folder_rounded),
  ]);
}

class AddVehicleScr extends StatefulWidget {
  final bool edit;
  const AddVehicleScr({super.key, this.edit = false});
  @override
  State<AddVehicleScr> createState() => _AVS();
}

class _AVS extends State<AddVehicleScr> {
  String? photo;
  bool picking = false;

  Future<void> choosePhoto() async {
    if (picking) return;
    setState(() => picking = true);
    try {
      final selected = await selectVehiclePhoto();
      if (mounted && selected != null) photo = selected;
    } on FormatException catch (error) {
      if (mounted) toast(context, error.message);
    } catch (_) {
      if (mounted) toast(context, 'Photo picker unavailable. Restart the app and reload the page.');
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  late String type, fuel;
  late final TextEditingController mk, md, yr, pl, km;
  @override
  void initState() {
    super.initState();
    final v = widget.edit ? S.v : {'name': '', 'year': '', 'fuel': 'Petrol', 'km': '', 'plate': '', 'type': 'Car'};
    if (widget.edit) photo = S.v['photoPreview'] as String?;
    final parts = (v['name'] as String).split(' ');
    type = v['type']; fuel = v['fuel'];
    mk = TextEditingController(text: parts.first);
    md = TextEditingController(text: parts.skip(1).join(' '));
    yr = TextEditingController(text: '${v['year']}');
    pl = TextEditingController(text: '${v['plate']}');
    km = TextEditingController(text: '${v['km']}');
  }

  @override
  Widget build(BuildContext c) => Pg(widget.edit ? 'Edit Vehicle' : 'Add Vehicle', () => [
    Row(children: [for (final t in ['Car', 'Motorcycle']) Expanded(child: Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: SizedBox(width: double.infinity, child: Center(child: PitText(t))), selected: type == t, onSelected: (_) => setState(() => type = t))))]),
    Card2(onTap: choosePhoto, Column(children: [
      if (picking) const LinearProgressIndicator()
      else if (photo == null) ...[
        const Icon(Icons.cloud_upload_outlined, size: 34, color: navy),
        const PitText('Choose vehicle photo (JPG or PNG)', style: TextStyle(fontWeight: FontWeight.w700)),
        const PitText('JPG or PNG · up to 5 MB', style: TextStyle(color: mute, fontSize: 12)),
      ] else ...[
        vPic({'photoPreview': photo, 'type': type}, h: 132),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          TextButton(onPressed: choosePhoto, child: const PitText('Replace photo')),
          TextButton(onPressed: () => setState(() => photo = null),
              child: const PitText('Remove', style: TextStyle(color: red))),
        ]),
      ],
    ]), color: sky),
    row2(Fld('Make *', c: mk), Fld('Model *', c: md)),
    Fld('Model year *', c: yr, k: TextInputType.number),
    Fld('Registration number *', c: pl),
    Dd('Fuel type', fuel, const ['Petrol', 'Diesel', 'Hybrid', 'Electric'], (x) => setState(() => fuel = x)),
    Fld('Current odometer (km) *', c: km, k: TextInputType.number),
    Btn(widget.edit ? 'Save Changes' : 'Save Vehicle', () {
      if (picking) return toast(c, 'Wait for the photo preview.');
      if (mk.text.isEmpty || yr.text.isEmpty || pl.text.isEmpty || km.text.isEmpty) return toast(c, 'Please fill all required fields');
      if ((int.tryParse(km.text) ?? -1) < 0 || int.tryParse(yr.text) == null) return toast(c, 'Check year and mileage');
      if (S.vehicles.any((v) => (!widget.edit || v['id'] != S.v['id']) && v['plate'].toString().trim().toUpperCase() == pl.text.trim().toUpperCase())) return toast(c, 'Registration already added');
      final m = <String,dynamic>{if (widget.edit) ...Map<String,dynamic>.from(S.v) else 'id': FirebaseFirestore.instance.collection('vehicles').doc().id, 'name': '${mk.text} ${md.text}'.trim(), 'year': yr.text, 'fuel': fuel, 'km': int.tryParse(km.text) ?? 0, 'plate': pl.text, 'type': type};
      if (photo == null) {
        m.remove('photoPreview');
      } else {
        m['photoPreview'] = photo;
      }
      if (widget.edit) { S.vehicles[S.sel] = m; } else { S.vehicles.add(m); S.sel = S.vehicles.length - 1; }
      S.upd();
      Navigator.pop(c);
    }, i: Icons.check_rounded),
  ]);
}

class OverviewScr extends StatelessWidget {
  const OverviewScr({super.key});
  @override
  Widget build(BuildContext c) => Pg('Vehicle Overview', actions: [IconButton(onPressed: () => go(c, '/edit'), icon: const Icon(Icons.edit_rounded))], () {
    final v = S.v;
    return [
      Card2(g: grad, Row(children: [SizedBox(width: 110, child: vPic(v, h: 72)), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [PitText(v['name'],translate:false, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)), PitText('${v['year']} · ${v['fuel']} · ${v['plate']}', style: const TextStyle(color: Colors.white70))]))])),
      row2(Card2(color: sky, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.build_rounded, color: navy), PitText('Next reminder', style: TextStyle(color: mute, fontSize: 12)), PitText(S.next?['d'] ?? 'None', style: TextStyle(fontWeight: FontWeight.w900, color: navy))])),
          Card2(color: const Color(0xFFE3EAF5), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.description_rounded, color: navy), PitText('Documents', style: TextStyle(color: mute, fontSize: 12)), PitText('${S.docs.length} records', style: TextStyle(fontWeight: FontWeight.w900, color: navy))]))),
      Card2(color: navy, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const PitText('Monthly expenses', style: TextStyle(color: Colors.white70)),
        PitText(rs(S.total), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        Bars(S.monthly, S.months, dark: true),
      ])),
      for (final t in [[Icons.history_rounded, 'Service history', '${S.services.length} records kept together', '/history'], [Icons.folder_rounded, 'Documents', 'Registration, insurance & tax', '/docs'], [Icons.trending_up_rounded, 'Resale estimate', 'Know what it’s worth', '/resale']])
        Card2(onTap: () => go(c, t[3] as String), Row(children: [IBox(t[0] as IconData), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [PitText(t[1] as String, style: const TextStyle(fontWeight: FontWeight.w800)), PitText(t[2] as String, style: const TextStyle(color: mute, fontSize: 12))])), const Icon(Icons.chevron_right)])),
    ];
  });
}

class AddReminderScr extends StatefulWidget {
  const AddReminderScr({super.key});
  @override
  State<AddReminderScr> createState() => _ARS();
}

class _ARS extends State<AddReminderScr> {
  final t = TextEditingController(), odo = TextEditingController();
  String type = 'Service', rep = 'Does not repeat', notify = '1 day before', date = fmt(DateTime.now());
  @override
  Widget build(BuildContext c) => Pg('Add Reminder', () => [
    Head('Give your future self a helpful heads-up.', 'In-app alerts use the selected date or saved odometer. Set a new mileage threshold after it is reached.'),
    Dd('Reminder type', type, const ['Service', 'Insurance', 'Token tax', 'Registration', 'Other'], (x) => setState(() => type = x)),
    Fld('Title *', c: t, h: 'e.g. Engine oil change'),
    Card2(onTap: () async { final d = await pickDate(c); if (d != null) setState(() => date = d); }, Row(children: [Icon(Icons.calendar_month, color: accentInk(c)), const SizedBox(width: 10), PitText('Date: $date', style: const TextStyle(fontWeight: FontWeight.w700)), const Spacer(), const Icon(Icons.edit_calendar, color: mute)])),
    Fld('Odometer threshold (km)', c: odo, h: 'Optional · e.g. 46,000', k: TextInputType.number),
    Dd('Repeat', rep, const ['Does not repeat', 'Monthly', 'Every 6 months', 'Yearly'], (x) => setState(() => rep = x)),
    Dd('Notify me', notify, const ['On the day', '1 day before', '3 days before', '1 week before'], (x) => setState(() => notify = x)),
    Btn('Save Reminder', () {
      if (S.vehicles.isEmpty) return toast(c,'Select a vehicle.');
      if (t.text.trim().isEmpty) return toast(c, 'Enter a title');
      final raw=odo.text.trim();
      if(raw.isNotEmpty && (!RegExp(r'^(?:[0-9]+|[0-9]{1,3}(?:,[0-9]{3})+)$').hasMatch(raw) ||
          (int.tryParse(raw.replaceAll(',',''))??0)<=0)) return toast(c,'Enter a positive odometer reading.');
      
      S.reminders.add({'type':type, 'odo':int.tryParse(raw.replaceAll(',','')), 'repeat':rep, 'notify':notify, 't': t.text, 'd': date, 'v': S.v['name'], 'done': false});
      S.upd();
      Navigator.pop(c);
    }, i: Icons.alarm_add_rounded),
  ]);
}

class ServiceHistoryScr extends StatefulWidget {
  const ServiceHistoryScr({super.key});
  @override
  State<ServiceHistoryScr> createState() => _SHS();
}

class _SHS extends State<ServiceHistoryScr> {
  String f = 'All services';
  @override
  Widget build(BuildContext c) => Pg('Service History', () {
    final idx = [for (var i = 0; i < S.services.length; i++) if (f == 'All services' || (f == 'Oil & filter' && '${S.services[i]['t']}'.contains('Oil')) || (f == 'Brakes' && '${S.services[i]['t']}'.contains('Brake'))) i];
    return [
      Head('A well-kept history.', 'Every little thing you’ve done for your ${S.v['name']}.'),
      chips(const ['All services', 'Oil & filter', 'Brakes'], f, (x) => setState(() => f = x)),
      for (final i in idx)
        Card2(onTap: () { S.svc = i; go(c, '/servicedetail'); }, Row(children: [
          Column(children: [Container(width: 12, height: 12, decoration: const BoxDecoration(color: teal, shape: BoxShape.circle)), Container(width: 2, height: 60, color: teal.withOpacity(.3))]),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [PitText(S.services[i]['d'], style: const TextStyle(color: mute, fontSize: 11, fontWeight: FontWeight.w700)), PitText(S.services[i]['t'], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)), PitText('${S.services[i]['w']} · ${S.services[i]['km']} km', style: const TextStyle(color: mute, fontSize: 12))])),
          PitText(rs(S.services[i]['c']), style: const TextStyle(fontWeight: FontWeight.w900, color: navy)),
        ])),
      Btn('Add Service Record', () => go(c, '/addservice'), i: Icons.add_rounded),
    ];
  });
}

class AddServiceScr extends StatefulWidget {
  const AddServiceScr({super.key});
  @override
  State<AddServiceScr> createState() => _ASS();
}

class _ASS extends State<AddServiceScr> {
  final km = TextEditingController(), w = TextEditingController(), cost = TextEditingController(), n = TextEditingController();
  String type = 'Oil & filter change', date = fmt(DateTime.now());
  @override
  Widget build(BuildContext c) => Pg('Add Service Record', () => [
    Head('A record today.', 'Confidence down the road.'),
    Dd('Service type', type, const ['Oil & filter change', 'Brake inspection', 'Tyre rotation', 'AC service', 'Other'], (x) => setState(() => type = x)),
    Card2(onTap: () async { final d = await pickDate(c); if (d != null) setState(() => date = d); }, Row(children: [Icon(Icons.calendar_month, color: accentInk(c)), const SizedBox(width: 10), PitText('Date: $date', style: const TextStyle(fontWeight: FontWeight.w700))])),
    Fld('Mileage (km) *', c: km, k: TextInputType.number),
    Fld('Workshop *', c: w, h: 'Workshop name'),
    Fld('Cost (Rs) *', c: cost, k: TextInputType.number, h: '4,500'),
    Fld('Notes', c: n, lines: 3, h: 'Parts replaced, observations...'),
    Btn('Save Record', () {
      if (km.text.isEmpty || w.text.isEmpty || cost.text.isEmpty) return toast(c, 'Fill required fields');
      final amt = int.tryParse(cost.text.replaceAll(',', '')) ?? 0;
      if (amt <= 0 || (int.tryParse(km.text) ?? -1) < 0) return toast(c, 'Check cost and mileage');
      final key = DateTime.now().microsecondsSinceEpoch.toString();
      S.services.insert(0, {'id':key, 't': type, 'd': date, 'w': w.text, 'km': int.tryParse(km.text) ?? 0, 'c': amt, 'n': n.text.isEmpty ? 'No notes.' : n.text});
      S.expenses.add({'c': 'Maintenance', 'a': amt, 'n': type, 'd':date, 'serviceId':key});
      S.upd();
      Navigator.pop(c);
    }, i: Icons.check_rounded),
  ]);
}

class ServiceDetailScr extends StatelessWidget {
  const ServiceDetailScr({super.key});
  @override
  Widget build(BuildContext c) => Pg('Service Detail', () {
    if (S.svc >= S.services.length) return <Widget>[];
    final s = S.services[S.svc];
    Widget kv(String a, String b) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [PitText(a, style: const TextStyle(color: mute)), const Spacer(), PitText(b, style: const TextStyle(fontWeight: FontWeight.w800))]));
    return [
      PitText(s['t'], style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: navy)),
      PitText(s['d'], style: const TextStyle(color: mute)),
      const SizedBox(height: 8), const Align(alignment: Alignment.centerLeft, child: Tag('SERVICE COMPLETED', teal)), const SizedBox(height: 14),
      Card2(Column(children: [kv('Vehicle', S.v['name']), kv('Workshop', s['w']), kv('Odometer', '${s['km']} km')])),
      lbl('Work carried out'),
      Card2(Column(children: [kv(s['t'], rs(s['c'])), const Divider(), kv('Total cost', rs(s['c']))])),
      lbl('Service notes'),
      Card2(PitText(s['n'],translate:false, style: const TextStyle(color: mute, height: 1.4))),
      Card2(onTap: () => toast(c, 'Sample receipt (fictional)'), const Row(children: [IBox(Icons.receipt_long), SizedBox(width: 12), Expanded(child: PitText('View sample receipt', style: TextStyle(fontWeight: FontWeight.w800))), Icon(Icons.chevron_right)])),
      Btn('Edit Record', () => toast(c, 'Edit record (demo)'), i: Icons.edit_rounded),
      Btn('Delete', () { S.expenses.removeWhere((e) => s["id"] != null && e["serviceId"] == s["id"]); S.services.removeAt(S.svc); S.upd(); Navigator.pop(c); }, out: true, i: Icons.delete_outline),
    ];
  });
}

// ---------------- D. AI FEATURES ----------------
class ScannerScr extends StatefulWidget {
  final bool bill;
  const ScannerScr({super.key, required this.bill});
  @override
  State<ScannerScr> createState() => _SCS();
}

class _SCS extends State<ScannerScr> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
  bool busy = false;
  @override
  void dispose() { a.dispose(); super.dispose(); }
  Future<void> scan() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final image = await selectVehiclePhoto();
      if (!mounted || image == null) return;
      final result = await askBackend(widget.bill ? 'bill' : 'warning', {'image':image});
      if (!mounted) return;
      if (result['error'] != null) {
        toast(context,result['error']);
        return;
      }
      final record = <String,dynamic>{
        ...result, 'bill':widget.bill, 'd':fmt(DateTime.now()),
        'scanId':DateTime.now().microsecondsSinceEpoch.toString(),
        if (widget.bill) 't':'Bill · ${rs(result["total"])}',
      };
      S.scans.insert(0,record);
      S.scanRes = record;
      S.upd();
      go(context,widget.bill ? '/billresult' : '/warningresult');
    } on FormatException catch (e) {
      if (mounted) toast(context,e.message);
    } catch (_) {
      if (mounted) toast(context,'Scan failed. Check the photo and backend.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF06152B), Color(0xFF0B2A4F)], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
      child: SafeArea(child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [IconButton(onPressed: () => Navigator.pop(c), icon: const Icon(Icons.arrow_back, color: Colors.white)), PitText(widget.bill ? 'Bill Scanner' : 'Warning Light Scanner', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)), const Spacer(), const Tag('AI', teal)]),
        const SizedBox(height: 16),
        PitText(widget.bill ? 'Clarity for every bill.' : 'What’s that light?', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
        const PitText('Selecting a photo sends it to Google Gemini. Hide personal details first. Results are saved to your garage.', style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 24),
        Expanded(child: Container(
          width: double.infinity,
          decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(28), border: Border.all(color: teal, width: 2)),
          child: Stack(alignment: Alignment.center, children: [
            Padding(padding: const EdgeInsets.all(34), child: pic(widget.bill ? 'receipt' : 'warning')),
            AnimatedBuilder(animation: a, builder: (_, __) => Align(alignment: Alignment(0, -1 + 2 * a.value), child: Container(height: 3, margin: const EdgeInsets.symmetric(horizontal: 20), decoration: BoxDecoration(color: teal, boxShadow: [BoxShadow(color: teal, blurRadius: 14)])))),
            if (busy) Container(decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(26)), child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(color: teal), SizedBox(height: 14), PitText('AI is analysing…', style: TextStyle(color: Colors.white))]))),
          ]),
        )),
        const SizedBox(height: 20),
        Btn('Select photo and analyse', busy ? () {} : scan, i: Icons.upload_rounded),
        Center(child: TextButton.icon(onPressed: () => go(c, '/scans'), icon: const Icon(Icons.history, color: Colors.white), label: const PitText('View scan history', style: TextStyle(color: Colors.white)))),
      ]))),
    ),
  );
}

class WarningResultScr extends StatelessWidget {
  const WarningResultScr({super.key});
  @override
  Widget build(BuildContext c) => Pg('Warning Light Result', () {
    final r = S.scanRes;
    return [
      Head(r['t'], 'AI suggestion · ${r["d"]}'),
      Card2(Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
        Tag(r['urgent'] == true ? 'Potentially urgent' : 'Check with a mechanic', r['urgent'] == true ? red : amber),
        const SizedBox(height:12),
        PitText(r['meaning']),
      ])),
      const PitText('A photo cannot confirm a fault or whether it is safe to drive. Verify the symbol in your vehicle manual and seek qualified help.'),
      Btn('Find a Mechanic', () => go(c, '/map'), i: Icons.location_on),
    ];
  });
}

Future<void> submitExpense(BuildContext c, Map<String,dynamic> entry,
    {bool fromBill = false}) async {
  if (S.busy) {
    toast(c, 'Sync in progress. Wait for the blue bar to finish.');
    return;
  }
  final route = ModalRoute.of(c);
  try {
    await S.saveExpense(entry).timeout(const Duration(seconds: 15));
    if (!c.mounted || route?.isCurrent != true) return;
    final label = S.owner == null ? 'Guest only' : 'Saved';
    toast(c, '$label · ${rs(entry["a"])} · ${entry["d"]}');
    if (fromBill) {
      Navigator.pushReplacementNamed(c, '/expenses');
    } else {
      Navigator.pop(c);
    }
  } on TimeoutException {
    if (c.mounted) toast(c, 'Sync still pending. Check your connection before closing.');
  } on StateError catch (e) {
    if (c.mounted) toast(c, e.message);
  } catch (e) {
    if (c.mounted) toast(c, 'Expense error: ${e.runtimeType}. Please retry.');
  }
}

class BillResultScr extends StatelessWidget {
  const BillResultScr({super.key});
  @override
  Widget build(BuildContext c) => Pg('Bill Analysis', () {
    final r = S.scanRes;
    final saved = S.expenses.any((e) => e['scanId'] == r['scanId']);
    return [
      Head('Review bill · ${r["d"]}', 'Check every line against your receipt. Price limits are examples only.'),
      Card2(g: grad, PitText('Line total · ${rs(r["total"])}',style:const TextStyle(color:Colors.white,fontSize:25))),
      for (final i in r['items'] as List)
        Card2(ListTile(title:PitText(i['n'],translate:false),trailing:PitText(rs(i['a'])),
          subtitle:PitText(i['hi']==null ? 'No comparison available' :
            i['a'] > i['hi'] ? 'Above sample limit · ${rs(i["hi"])}' : 'Within sample limit · ${rs(i["hi"])}'))),
      if (S.busy) const PitText('Syncing…')
      else if (saved && S.issue == null)
        Btn('View in Expenses', () => go(c, '/expenses'), i: Icons.receipt_long)
      else Btn(saved ? 'Retry saving bill' : 'Confirm and save as expense', () {
        submitExpense(c, <String,dynamic>{
          'expenseId':'bill-${r["scanId"]}', 'scanId':r['scanId'],
          'c':'Maintenance', 'a':r['total'], 'n':'Scanned bill', 'd':r['d'],
        }, fromBill:true);
      }, i: Icons.save_alt_rounded),
    ];
  });
}

class ChatScr extends StatefulWidget {
  const ChatScr({super.key});
  @override
  State<ChatScr> createState() => _CS();
}

class _CS extends State<ChatScr> {
  final t = TextEditingController();
  final sc = ScrollController();
  bool typing = false;
  final msgs = <List>[[false, 'Hi ${S.user}. I’m your PitStop assistant. Ask me about your ${S.v['name']}, a warning light, or your running costs.']];
  void send(String m) async {
    if (typing || m.trim().isEmpty) return;
    setState(() { msgs.add([true, m]); typing = true; t.clear(); });
    final data = await askBackend('chat',{
      'question':m.trim(),'vehicle':S.v['name'],'total':S.total,'fuel':S.cat('Fuel'),
      'reminder':S.next == null ? 'None' : "${S.next!['t']} · ${S.next!['d']}",
    });
    if (!mounted) return;
    setState(() { typing = false; msgs.add([false, data['reply'] ?? data['error']]); });
    await Future.delayed(const Duration(milliseconds: 100));
    if (sc.hasClients) sc.animateTo(sc.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    backgroundColor:Theme.of(c).scaffoldBackgroundColor,
    appBar: AppBar(title: const PitText('AI Assistant', style: TextStyle(color: navy, fontWeight: FontWeight.w800)), backgroundColor: Colors.transparent, foregroundColor: accentInk(c)),
    body: Column(children: [
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Card2(g: grad, Row(children: [ClipOval(child: pic('bot', w: 50, h: 50, fit: BoxFit.cover)), const SizedBox(width: 12), const Expanded(child: PitText('General questions and vehicle name go to Gemini. Avoid personal details.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)))]))),
      Expanded(child: ListView(controller: sc, padding: const EdgeInsets.symmetric(horizontal: 20), children: [
        for (final m in msgs) Align(alignment: m[0] ? Alignment.centerRight : Alignment.centerLeft, child: Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14), constraints: const BoxConstraints(maxWidth: 290), decoration: BoxDecoration(gradient: m[0] ? grad : null, color: m[0] ? null : panelColor(c), borderRadius: BorderRadius.circular(20)), child: PitText(m[1],translate:false, style: TextStyle(color: m[0] ? Colors.white : ink, height: 1.4)))),
        if (typing) const Padding(padding: EdgeInsets.all(8), child: PitText('PitStop AI is typing…', style: TextStyle(color: mute))),
      ])),
      SafeArea(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [for (final q in ['What does this warning mean?', 'What is my next reminder?', 'Explain my vehicle expenses.']) Padding(padding: const EdgeInsets.only(right: 8), child: ActionChip(label: PitText(q), onPressed: () => send(q)))])),
        const SizedBox(height: 8),
        Row(children: [Expanded(child: TextField(controller: t, onSubmitted: send, decoration: const InputDecoration(hintText: 'Ask about your vehicle...'))), const SizedBox(width: 8), IconButton.filled(onPressed: () => send(t.text), icon: const Icon(Icons.send_rounded), style: IconButton.styleFrom(backgroundColor: navy))]),
      ]))),
    ]),
  );
}

class ScanHistoryScr extends StatefulWidget {
  final bool tab;
  const ScanHistoryScr({super.key, this.tab = false});
  @override
  State<ScanHistoryScr> createState() => _SHiS();
}

class _SHiS extends State<ScanHistoryScr> {
  String f = 'All';
  @override
  Widget build(BuildContext c) => Pg('Scan', nav: widget.tab, () {
    final l = S.scans.where((s) => f == 'All' || (f == 'Bills') == s['bill']).toList();
    return [
      const Head('A little clarity, saved.', 'Your warning light scans and bill analyses.'),
      Row(children: [
        Expanded(child: Card2(g: tealGrad, onTap: () => go(c, '/warning'), const Column(children: [Icon(Icons.warning_amber_rounded, color: Colors.white, size: 36), SizedBox(height: 6), PitText('Warning light', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800))]))),
        const SizedBox(width: 12),
        Expanded(child: Card2(g: grad, onTap: () => go(c, '/bill'), const Column(children: [Icon(Icons.receipt_long_rounded, color: Colors.white, size: 36), SizedBox(height: 6), PitText('Scan a bill', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800))]))),
      ]),
      chips(const ['All', 'Warning Lights', 'Bills'], f, (x) => setState(() => f = x)),
      for (final s in l) Card2(onTap: () { if (s['scanId'] == null) return toast(c,'Old demo scan. Please scan again.');
        S.scanRes = Map<String,dynamic>.from(s);
        go(c, s['bill'] ? '/billresult' : '/warningresult'); }, Row(children: [IBox(s['bill'] ? Icons.receipt_long : Icons.warning_amber_rounded, c: s['bill'] ? teal : amber), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [PitText(s['t'], style: const TextStyle(fontWeight: FontWeight.w800)), PitText('${s['bill'] ? 'Bills' : 'Warning Lights'} · ${s['d']} · ${S.v['name']}', style: const TextStyle(color: mute, fontSize: 12))])), const Icon(Icons.chevron_right)])),
    ];
  });
}

// ---------------- E. MECHANICS ----------------
Future<void> openLink(BuildContext c, Uri uri) async {
  try {
    if(await launchUrl(uri)) return;
  } catch (_) {}
  if(c.mounted) toast(c,'Cannot open this link on this device.');
}

Widget wsCard(BuildContext c,int i) {
  final w = S.workshops[i];
  return Card2(onTap:(){S.ws=i; go(c,'/workshop');},Row(children:[
    const IBox(Icons.build_rounded),const SizedBox(width:12),
    Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      PitText(w['n'],translate:false,style:const TextStyle(fontWeight:FontWeight.w900,fontSize:16)),
      PitText(listingLabel(w),style:const TextStyle(color:navy)),
      PitText(w['a'],style:const TextStyle(color:mute,fontSize:12)),
    ])),const Icon(Icons.chevron_right),
  ]));
}

class MapScr extends StatefulWidget {
  const MapScr({super.key});
  @override
  State<MapScr> createState()=>_MapScreen();
}

String cityKey(String value) => value.toLowerCase().replaceAll(RegExp(r'[ .,_-]'),'');

List<List<Object>> matchCities(String text, String region) {
  final key=cityKey(text);
  final found=pkPlaces.where((p)=>(region=='All'||p[1]==region) &&
      (cityKey(p[0] as String).contains(key)||cityKey(p[4] as String).contains(key))).toList();
  int rank(List<Object> p) {
    final n=cityKey(p.first as String);
    return n==key?0:n.startsWith(key)?1:2;
  }
  found.sort((a,b){
    final r=rank(a).compareTo(rank(b));
    return r!=0?r:a.first.toString().compareTo(b.first.toString());
  });
  return found;
}

Uri repairSearch(String where,String kind) => Uri.https('www.google.com','/maps/search/',{
  'api':'1','query':'${kind=="Motorcycle"?"motorcycle":"auto"} repair near $where'});
class ChooseCity extends StatefulWidget {
  final String kind;
  const ChooseCity(this.kind,{super.key});
  @override
  State<ChooseCity> createState()=>_CityState();
}
class _CityState extends State<ChooseCity> {
  String q='',region='All';
  @override
  Widget build(BuildContext c) {
    final results=matchCities(q,region);
    final regions=pkPlaces.map((p)=>p[1] as String).toSet().toList()..sort();
    return Scaffold(backgroundColor:Theme.of(c).scaffoldBackgroundColor,appBar:AppBar(title:const PitText('Choose a city')),
      body:SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(16,8,16,4),child:Column(children:[
        TextField(onChanged:(x)=>setState(()=>q=x.trim()),
          decoration:const InputDecoration(hintText:'Search Pakistan by city or town',prefixIcon:Icon(Icons.search))),
        const SizedBox(height:10),
        chips(['All',...regions],region,(x)=>setState(()=>region=x)),
        Align(alignment:Alignment.centerLeft,child:PitText('${results.length} locations · Approximate centres',style:const TextStyle(color:mute))),
        if(q.isNotEmpty)TextButton(onPressed:()=>openLink(c,repairSearch('$q, Pakistan',widget.kind)),
          child:const PitText('Search this place in Google Maps')),
        Expanded(child:ListView.builder(key:ValueKey('$q-$region'),itemCount:results.length,itemBuilder:(ctx,i) {
          final p=results[i];
          return ListTile(leading:const Icon(Icons.location_on_outlined,color:navy),
            title:PitText(p[0] as String),subtitle:PitText('${p[1]} · ${(p[2] as num).toStringAsFixed(2)}, ${(p[3] as num).toStringAsFixed(2)}'),
            trailing:const Icon(Icons.chevron_right),onTap:()=>Navigator.pop(ctx,p));
        })),
        TextButton(onPressed:()=>openLink(c,Uri.parse('https://www.geonames.org/')),
          child:const PitText('City data · PitStop + GeoNames (CC BY 4.0)')),
      ]))));
  }
}

class _MapScreen extends State<MapScr> {
  LatLng center=const LatLng(30.35,69.35);
  bool loading=false, national=true;
  double zoom=5;
  String message='Choose a city, use GPS or tap the map.';
  String kind='All',area='Pakistan';
  String? city;
  @override
  void initState(){super.initState();S.workshops.clear();S.ws=0;}
  void select(LatLng point,String label,{String? name}){
    center=point;area=label;city=name;national=false;zoom=12;
    S.workshops.clear();S.ws=0;
    kind='All';
    S.workshops.addAll(directory(city));
    message=S.workshops.isEmpty?'Tap Search this area for nearby workshops.':
        '${S.workshops.length} saved contacts. Open List view or search for live pins.';
  }
  Future<void> choose() async {
    final p=await Navigator.push<List<Object>>(context,MaterialPageRoute<List<Object>>(builder:(_)=>ChooseCity(kind)));
    if(!mounted||p==null) return;
    setState(()=>select(LatLng((p[2] as num).toDouble(),(p[3] as num).toDouble()),'${p[0]}, ${p[1]}',name:p[0] as String));
  }
  Future<void> search({bool gps=false}) async {
    if(loading) return;
    setState((){loading=true;message=gps?'Getting your location…':'Looking for workshops…';S.workshops.clear();});
    var locating=gps;
    try {
      if(gps){
        var permission=await Geolocator.checkPermission();
        if(permission==LocationPermission.denied) permission=await Geolocator.requestPermission();
        if(permission==LocationPermission.deniedForever) throw Exception('Permission blocked');
        final pos=await Geolocator.getCurrentPosition().timeout(const Duration(seconds:18));
        if(!mounted)return;
        setState((){
          select(LatLng(pos.latitude,pos.longitude),'My location');
          message='Looking for workshops…';
        });
        locating=false;
      }
      final results=await nearby(center);
      if(!mounted)return;
      S.workshops..clear()..addAll(results);
      if(results.isEmpty) S.workshops.addAll(directory(city));
      S.ws=0;
      message=results.isEmpty?(S.workshops.isEmpty?'No mapped workshops nearby. Try Google Maps for this area.':'No live matches. Saved city contacts are available.'): 
        '''${results.length} workshops · ${results.first['offline']==true?'Saved OSM index':'Online OSM'} · within 10 km straight-line.''';
    } on MapSearchError catch(error){
      if(mounted)message=error.message;
    } catch(_){
      if(mounted)message=locating?'Location unavailable. Choose a city or tap a pin.':'Live search failed. Try Google Maps for this area.';
    } finally {
      if(mounted)setState((){
        loading=false;
        if(S.workshops.isEmpty && directory(city).isNotEmpty){
          S.workshops.addAll(directory(city));
          message='Live pins unavailable. Open List view for saved city contacts.';
        }
      });
    }
  }
  @override
  Widget build(BuildContext c)=>Pg('Mechanic Map',actions:[
    TextButton.icon(onPressed:loading||S.workshops.isEmpty?null:()=>go(c,'/mechanics'),icon:const Icon(Icons.list),label:const PitText('List view'))
  ],(){
    final indices=S.workshops.asMap().keys.where((i)=>kind=='All'||S.workshops[i]['v']==kind).toList();
    return [
      Head(area,message),
      if(!loading && directory(city).isNotEmpty)
        Btn('View ${directory(city).length} saved contacts',() {
          setState(() {
            S.workshops..clear()..addAll(directory(city)); S.ws=0;
            kind='All';message='Saved directory · Call to confirm details.';
          });
          go(c,'/mechanics');
        },i:Icons.list_alt),
      if(!loading) Btn(national?'Choose a city':'Change city',choose,i:Icons.location_city),

      ClipRRect(borderRadius:BorderRadius.circular(24),child:SizedBox(height:280,
        child:fm.FlutterMap(key:ValueKey(center),options:fm.MapOptions(
          initialCenter:center,initialZoom:zoom,maxZoom:19,
          onTap:(_,point){
            if(loading) return;
            setState(()=>select(point,'Selected pin'));
          }),children:[
          fm.TileLayer(urlTemplate:'https://tile.openstreetmap.org/{z}/{x}/{y}.png',userAgentPackageName:'com.example.pitstop1'),
          fm.MarkerLayer(markers:[
            if(!national) fm.Marker(point:center,child:const Icon(Icons.my_location,color:Colors.blue,size:28)),
            for(final i in indices) if(S.workshops[i]['point']!=null) fm.Marker(point:S.workshops[i]['point'],width:36,height:36,
              child:GestureDetector(onTap:loading?null:(){S.ws=i;go(c,'/workshop');},
                child:const CircleAvatar(backgroundColor:navy,child:Icon(Icons.build,color:Colors.white,size:18)))),
          ]),
          Align(alignment:Alignment.bottomRight,child:Material(color:panelColor(c),child:InkWell(
            onTap:()=>openLink(c,Uri.parse('https://www.openstreetmap.org/copyright')),
            child:const Padding(padding:EdgeInsets.all(4),child:PitText('© OpenStreetMap contributors',style:TextStyle(color:navy,fontSize:12)))))),
        ]))),
      const SizedBox(height:10),
      const PitText('Search sends an approximate pin via PitStop to Overpass. Location is optional.',style:TextStyle(color:mute)),
      if(loading) const LinearProgressIndicator() else ...[
        Btn('Use my location',()=>search(gps:true),i:Icons.my_location),
        if(!national) Btn('Search this area',()=>search(),out:true,i:Icons.search),
      ],
      chips(const ['All','Car','Motorcycle'],kind,(x)=>setState(()=>kind=x)),
      if(!national) TextButton.icon(icon:const Icon(Icons.open_in_new),onPressed:(){
        final place=city==null?'${center.latitude.toStringAsFixed(3)},${center.longitude.toStringAsFixed(3)}':'$area, Pakistan';
        openLink(c,repairSearch(place,kind));
      },label:PitText(city==null?'Search this pin in Google Maps':'Google Maps · $city')),
      if(indices.isEmpty&&S.workshops.isNotEmpty) const PitText('No matching workshops. Try All.'),
      if(!loading) for(final i in indices) wsCard(c,i),
    ];
  });
}

class MechListScr extends StatefulWidget {
  const MechListScr({super.key});
  @override
  State<MechListScr> createState()=>_MLS();
}
class _MLS extends State<MechListScr> {
  String radius='10 km', kind='All', query='';
  @override
  Widget build(BuildContext c)=>Pg('Mechanic List',(){
    final indices=S.workshops.asMap().keys.where((i){
      final w=S.workshops[i];
      return (w['k']==null || w['k']<=int.parse(radius.split(' ').first)) &&
        (kind=='All'||w['v']==kind) && "${w['n']} ${w['a']}".toLowerCase().contains(query);
    }).toList();
    return [
      TextField(onChanged:(x)=>setState(()=>query=x.trim().toLowerCase()),decoration:const InputDecoration(hintText:'Workshop or street',prefixIcon:Icon(Icons.search))),
      const SizedBox(height:14),
      if(S.workshops.isNotEmpty && S.workshops.first['point']==null)
        const PitText('Saved city contacts · Confirm services by phone before visiting.')
      else chips(const ['2 km','5 km','10 km'],radius,(x)=>setState(()=>radius=x)),
      chips(const ['All','Car','Motorcycle'],kind,(x)=>setState(()=>kind=x)),
      if(indices.isEmpty) const PitText('No matches. Adjust your filters.'),
      for(final i in indices) wsCard(c,i),
      if(S.workshops.isNotEmpty && S.workshops.first['point']!=null) TextButton(onPressed:()=>openLink(c,Uri.parse('https://www.openstreetmap.org/copyright')),child:const PitText('© OpenStreetMap contributors')),
    ];
  });
}

class WorkshopScr extends StatelessWidget {
  const WorkshopScr({super.key});
  @override
  Widget build(BuildContext c)=>Pg('Workshop Profile',(){
    if(S.ws>=S.workshops.length) return [Btn('Find a workshop',()=>go(c,'/map'))];
    final w=S.workshops[S.ws];
    return [
      Head(w['n'],w['a']),
      Card2(PitText(listingLabel(w))),
      if(w['hours']!=null) Card2(PitText("Opening hours · ${w['hours']}")),
      if(w['phone']!=null) ...[
        SelectableText(w['phone']),
        Btn('Call',()=>openLink(c,Uri(scheme:'tel',path:w['phone'])),i:Icons.call),
      ] else const PitText('Phone number unavailable'),
      Btn('Directions',()=>openLink(c,w['point']==null?contactDirections(w):directions(w['point'])),i:Icons.directions),
      if(w['point']!=null) TextButton(onPressed:()=>openLink(c,Uri.parse("https://www.openstreetmap.org/${w['id']}")),child:const PitText('View on OpenStreetMap')),
      const PitText('Save a preferred time, then contact the workshop to confirm.'),
      if(S.vehicles.isNotEmpty) Btn('Book a visit',()=>go(c,'/book'),out:true,i:Icons.event_available),
    ];
  });
}

class ReviewScr extends StatefulWidget {
  const ReviewScr({super.key});
  @override
  State<ReviewScr> createState() => _RvS();
}

class _RvS extends State<ReviewScr> {
  int r = 0;
  final t = TextEditingController();
  @override
  Widget build(BuildContext c) => Pg('Write a Review', () => [
    const Head('How was your pit stop?', ''),
    Card2(PitText(S.bookings.isEmpty ? '' : '${S.bookings[S.bk]['w']} · ${S.bookings[S.bk]['s']}', style: const TextStyle(fontWeight: FontWeight.w800))),
    const PitText('Your rating', style: TextStyle(fontWeight: FontWeight.w700)),
    Row(children: [for (var i = 1; i <= 5; i++) IconButton(iconSize: 40, onPressed: () => setState(() => r = i), icon: Icon(i <= r ? Icons.star_rounded : Icons.star_border_rounded, color: amber))]),
    Fld('Review *', c: t, lines: 4, h: 'What went well? What could be better?'),
    Card2(onTap: () => toast(c, 'Photo picker (demo)'), const Column(children: [Icon(Icons.add_photo_alternate_outlined, color: navy), PitText('Add a photo (optional)')]), color: sky),
    Btn('Submit Review', () { if (r == 0 || t.text.isEmpty) return toast(c, 'Add a rating and review'); S.bookings[S.bk]['review'] = {'stars':r, 'text':t.text}; S.upd(); toast(c, 'Review added to your booking'); Navigator.pop(c); }, i: Icons.send),
  ]);
}

// ---------------- F. EXPENSES, INSIGHTS & SETTINGS ----------------
class ExpensesScr extends StatelessWidget {
  const ExpensesScr({super.key});
  @override
  Widget build(BuildContext c) => Pg('Expenses', fab: FloatingActionButton.extended(onPressed: () => go(c, '/addexpense'), backgroundColor: navy, foregroundColor: Colors.white, icon: const Icon(Icons.add), label: const PitText('Add Expense')), () => [
    const Head('Know where it goes.', 'Your running costs, clearly laid out.'),
    Card2(g: grad, Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const PitText('This month’s expenses', style: TextStyle(color: Colors.white70)), PitText(rs(S.total), style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900)), PitText(S.v['name'], style: const TextStyle(color: Colors.white70))])), const Icon(Icons.account_balance_wallet_rounded, color: teal, size: 44)])),
    for (final k in [['Fuel', navy], ['Maintenance', const Color(0xFF1B6BB5)], ['Other', teal]])
      Card2(Row(children: [Container(width: 12, height: 12, decoration: BoxDecoration(color: k[1] as Color, shape: BoxShape.circle)), const SizedBox(width: 10), PitText(k[0] as String, style: const TextStyle(fontWeight: FontWeight.w700)), const Spacer(), PitText(rs(S.cat(k[0] as String)), style: const TextStyle(fontWeight: FontWeight.w900))])),
    Row(children: [lbl('Monthly spending'), const Spacer(), TextButton(onPressed: () => go(c, '/reports'), child: const PitText('Reports ›'))]),
    Card2(Bars(S.monthly, S.months)),
    lbl('Recent transactions'),
    if (S.expenses.isEmpty) const PitText('No expenses for this vehicle yet.'),
    for (final e in S.expenses.reversed.take(6)) Card2(Row(children: [IBox(e['c'] == 'Fuel' ? Icons.local_gas_station : e['c'] == 'Maintenance' ? Icons.build : Icons.receipt, c: teal), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [PitText(e['n'],translate:false, style: const TextStyle(fontWeight: FontWeight.w800)), PitText("${e['c']} · ${e['d']}", style: const TextStyle(color: mute, fontSize: 12))])), PitText(rs(e['a']), style: const TextStyle(fontWeight: FontWeight.w900))])),
  ]);
}

class AddExpenseScr extends StatefulWidget {
  const AddExpenseScr({super.key});
  @override
  State<AddExpenseScr> createState() => _AES();
}

class _AES extends State<AddExpenseScr> {
  final expenseId = 'manual-${DateTime.now().microsecondsSinceEpoch}';
  String t = 'Fuel', date = fmt(DateTime.now());
  final a = TextEditingController(), l = TextEditingController(), o = TextEditingController(), st = TextEditingController();
  @override
  Widget build(BuildContext c) => Pg('Add Expense', () => [
    const Head('Every little expense.', 'A clearer big picture.'),
    chips(const ['Fuel', 'Maintenance', 'Other'], t, (x) => setState(() => t = x)),
    Fld('Amount (Rs) *', c: a, k: TextInputType.number, h: 'e.g. 5,000'),
    if (t == 'Fuel') Fld('Litres (optional)', c: l, k: const TextInputType.numberWithOptions(decimal:true), h: 'e.g. 20'),
    Card2(onTap: () async { final d = await pickDate(c); if (d != null) setState(() => date = d); }, Row(children: [Icon(Icons.calendar_month, color: accentInk(c)), const SizedBox(width: 10), PitText('Date: $date', style: const TextStyle(fontWeight: FontWeight.w700))])),
    Fld('Odometer (km)', c: o, k: TextInputType.number),
    Fld(t == 'Fuel' ? 'Station' : 'Description', c: st, h: t == 'Fuel' ? 'e.g. PSO, College Road' : 'e.g. Car wash'),
    if (S.busy) const PitText('Syncing…')
    else Btn('Save Expense', () {
      final raw = a.text.trim().replaceFirst(RegExp(r'^(?:rs\.?|pkr)\s*', caseSensitive:false), '');
      if (!RegExp(r'^(?:[0-9]+|[0-9]{1,3}(?:,[0-9]{3})+)(?:\.0+)?$').hasMatch(raw)) {
        return toast(c, 'Enter whole rupees, e.g. 1500');
      }
      final amount = int.tryParse(raw.split('.').first.replaceAll(',', ''));
      if (amount == null || amount <= 0) return toast(c, 'Enter a positive amount');
      final litres = double.tryParse(l.text.trim());
      if (t == 'Fuel' && l.text.trim().isNotEmpty &&
          (litres == null || !litres.isFinite || litres <= 0)) {
        return toast(c, 'Enter positive litres or leave blank');
      }
      final km = int.tryParse(o.text.trim().replaceAll(',', ''));
      if (o.text.trim().isNotEmpty && (km == null || km < 0)) {
        return toast(c, 'Check odometer or leave blank');
      }
      submitExpense(c, <String,dynamic>{
        'expenseId':expenseId, 'c':t, 'a':amount, 'd':date,
        if (km != null) 'km':km,
        if (t == 'Fuel' && litres != null) 'litres':litres,
        'n':st.text.trim().isEmpty ? t : st.text.trim(),
      });
    }, i: Icons.check),
  ]);
}

class ProfileScr extends StatelessWidget {
  final bool tab;
  const ProfileScr({super.key, this.tab = false});
  @override
  Widget build(BuildContext c) => Pg('Profile', nav: tab, () => [
    Center(child: Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(gradient: tealGrad, shape: BoxShape.circle), child: ClipOval(child: pic('avatar', w: 104, h: 104, fit: BoxFit.cover)))),
    const SizedBox(height: 12),
    Center(child: PitText(S.user,translate:false, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: navy))),
    Center(child: PitText(S.email,translate:false, style: const TextStyle(color: mute))),
    const Center(child: PitText('📍 Pakistan', style: TextStyle(color: mute))),
    const SizedBox(height: 16),
    Card2(g: S.premium ? tealGrad : grad, onTap: () => go(c, '/premium'), Row(children: [const Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 34), const SizedBox(width: 12), Expanded(child: PitText(S.premium ? 'Demo Premium active' : 'Demo Premium · Rs 499/month', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))), const Icon(Icons.chevron_right, color: Colors.white)])),
    for (final m in [
      [Icons.directions_car, 'My Garage', '/garage', '${S.vehicles.length} vehicles, one home'], [Icons.event, 'My Bookings', '/bookings', ''], [Icons.account_balance_wallet, 'Expenses & Reports', '/expenses', ''],
      [Icons.folder, 'Documents Vault', '/docs', ''], [Icons.history, 'Scan History', '/scans', ''], [Icons.trending_up, 'Resale Estimator', '/resale', ''], [Icons.notifications, 'Notifications', '/notifications', ''], [Icons.settings, 'Settings', '/settings', ''],
    ])
      Card2(onTap: () => go(c, m[2] as String), Row(children: [IBox(m[0] as IconData), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [PitText(m[1] as String, style: const TextStyle(fontWeight: FontWeight.w800)), if ((m[3] as String).isNotEmpty) PitText(m[3] as String, style: const TextStyle(color: mute, fontSize: 12))])), const Icon(Icons.chevron_right)])),
    Btn('Log out', () async {
      if (S.busy || S.dirty) return toast(c, 'Wait for sync or retry saving before logout');
      try {
        await FirebaseAuth.instance.signOut();
        if (c.mounted) Navigator.pushNamedAndRemoveUntil(c, '/login', (_) => false);
      } catch (_) {
        if (c.mounted) toast(c, 'Could not sign out. Retry.');
      }
    }, out: true, i: Icons.logout),
  ]);
}

class SettingsScr extends StatelessWidget {
  const SettingsScr({super.key});
  @override
  Widget build(BuildContext c) => Pg('Settings', () => [
    const Head('Make it yours.', 'Simple preferences. Clear choices.'),
    lbl('Preferences'),
    const Card2(PreferenceRow(language:true)),
    const Card2(PreferenceRow(language:false)),
    Card2(Row(children: [const IBox(Icons.notifications), const SizedBox(width: 12), const Expanded(child: PitText('Notifications', style: TextStyle(fontWeight: FontWeight.w700))), Switch(value: S.notif, onChanged: (v) { S.notif = v; S.upd(); })])),
    lbl('Information & support'),
    for (final t in [['Privacy', Icons.shield], ['Help & support', Icons.help]]) Card2(onTap: () => pitInfo(c,t[0] as String), Row(children: [IBox(t[1] as IconData), const SizedBox(width: 12), Expanded(child: PitText(t[0] as String, style: const TextStyle(fontWeight: FontWeight.w700))), const Icon(Icons.chevron_right)])),
    Card2(onTap: () => showAboutDialog(context: c, applicationName: 'PitStop', applicationVersion: 'Prototype v1.0', children: const [PitText('University project · Mobile Application Development')]), const Row(children: [IBox(Icons.info), SizedBox(width: 12), Expanded(child: PitText('About PitStop', style: TextStyle(fontWeight: FontWeight.w700)))])),
    Card2(onTap: () => Navigator.pushNamed(c, '/onboarding'), const Row(children: [IBox(Icons.replay), SizedBox(width: 12), Expanded(child: PitText('Replay onboarding', style: TextStyle(fontWeight: FontWeight.w700)))])),
    Btn('Log out', () async {
      if (S.busy || S.dirty) return toast(c, 'Wait for sync or retry saving before logout');
      try {
        await FirebaseAuth.instance.signOut();
        if (c.mounted) Navigator.pushNamedAndRemoveUntil(c, '/login', (_) => false);
      } catch (_) {
        if (c.mounted) toast(c, 'Could not sign out. Retry.');
      }
    }, out: true, i: Icons.logout),
  ]);
}
