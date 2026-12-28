import 'pit_preferences.dart';
import 'premium_plan.dart';
import "package:firebase_core/firebase_core.dart" show FirebaseException;
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'screens.dart';

const navy = Color(0xFF0B2A4F), teal = Color(0xFF14C8B0), sky = Color(0xFFD7EEFF), bg = Color(0xFFF1F6FC);
const amber = Color(0xFFFF9F43), red = Color(0xFFEF4B5F), ink = Color(0xFF16233B), mute = Color(0xFF6B7A90);
const grad = LinearGradient(colors: [Color(0xFF0B2A4F), Color(0xFF1B6BB5)], begin: Alignment.topLeft, end: Alignment.bottomRight);
const tealGrad = LinearGradient(colors: [Color(0xFF14C8B0), Color(0xFF1B8FD0)]);
const mo = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String rs(num n) => 'Rs ${n.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',')}';
String fmt(DateTime d) => '${d.day} ${mo[d.month - 1]} ${d.year}';
void go(BuildContext c, String r) => Navigator.pushNamed(c, r);
void toast(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: PitText(m), behavior: SnackBarBehavior.floating));
IconData vIcon(Map v) => v['type'] == 'Motorcycle' ? Icons.two_wheeler : Icons.directions_car_filled;

Widget pic(String n, {double? w, double? h, BoxFit fit = BoxFit.contain}) => Image.asset('assets/img/$n.png',
    width: w, height: h, fit: fit, errorBuilder: (_, __, ___) => Icon(Icons.image_rounded, size: (h ?? w ?? 48) * .5, color: navy));
Widget vPic(Map v, {double h = 110}) {
  Widget fallback() => pic(v['type'] == 'Motorcycle' ? 'bike' : 'car', h: h);
  final data = v['photoPreview'];
  if (data is! String || data.isEmpty) return fallback();
  try {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.memory(base64Decode(data), height: h, fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => fallback()),
    );
  } on FormatException {
    return fallback();
  }
}

class AppState extends ChangeNotifier {
  String user = 'Guest', email = '';
  int sel = 0, svc = 0, ws = 0, bk = 0;
  bool notif = true;
  DemoPlan? demoPlan;
  bool get premium => owner!=null && (demoPlan?.active(DateTime.now())??false);
  void setDemoPlan(DemoPlan plan){
    demoPlan=plan;
    notifyListeners();
  }
  Map<String, dynamic> scanRes = {};
  final vehicles = <Map>[];
  static const fields = ['reminders','services','expenses','docs','bookings','scans'];
  Map get v => vehicles[sel];
  // Use one writable row type both before and after a Firestore reload.
  static List<Map<String,dynamic>> copyRows(dynamic raw) => <Map<String,dynamic>>[
    for (final row in (raw as List? ?? const []))
      Map<String,dynamic>.from(row as Map),
  ];

  List<Map<String,dynamic>> rows(String key) {
    if (vehicles.isEmpty) return <Map<String,dynamic>>[];
    final raw = v[key];
    if (raw is List<Map<String,dynamic>>) return raw;
    final typed = copyRows(raw);
    v[key] = typed;
    return typed;
  }
  List<Map<String,dynamic>> get reminders => rows('reminders');
  List<Map<String,dynamic>> get services => rows('services');
  List<Map<String,dynamic>> get expenses => rows('expenses');
  List<Map<String,dynamic>> get docs => rows('docs');
  List<Map<String,dynamic>> get bookings => rows('bookings');
  List<Map<String,dynamic>> get scans => rows('scans');

  Future<void> saveExpense(Map<String,dynamic> entry) async {
    if (vehicles.isEmpty) throw StateError('Select a vehicle first.');
    final id = entry['expenseId'];
    final scan = entry['scanId'];
    final amount = entry['a'];
    if (id is! String || id.isEmpty || amount is! num || !amount.isFinite || amount <= 0) {
      throw StateError('Check the expense amount.');
    }
    parseDay(entry['d']);
    final list = expenses;
    final index = list.indexWhere((e) => e['expenseId'] == id ||
        (scan != null && e['scanId'] == scan));
    if (index < 0) {
      list.add(Map<String,dynamic>.from(entry));
    } else if (scan == null) {
      list[index] = Map<String,dynamic>.from(entry);
    }
    upd();
    await pending;
    if (issue != null || dirty) throw StateError('Not synced: ${issue ?? "retry"}');
  }

  String? owner;
  final saved = <String,String>{};
  String? issue;
  bool busy = false, dirty = false;
  Future<void> pending = Future.value();

  Future<void> open(User? account) async {
    await pending;
    final storedDemo = await DemoPlan.load(account?.uid);
    final loaded = <Map>[];
    String? selected;
    String name = 'Guest';
    bool alerts = true;
    if (account != null) {
      final ref = FirebaseFirestore.instance.collection('users').doc(account.uid);
      const source = GetOptions(source: Source.server);
      final profile = (await ref.get(source)).data();
      name = profile?['name'] ?? account.displayName ?? account.email?.split('@').first ?? 'User';
      selected = profile?['activeVehicleId'];
      alerts = profile?['notifications'] ?? true;
      final result = await ref.collection('vehicles').get(source);
      for (final doc in result.docs) {
        final data = doc.data();
        for (final key in fields) {
          data[key] = copyRows(data[key]);
        }
        loaded.add({...data, 'id': doc.id});
      }
      if (FirebaseAuth.instance.currentUser?.uid != account.uid) throw StateError('Session changed');
    }
    vehicles..clear()..addAll(loaded);
    user = name;
    email = account?.email ?? '';
    owner = account?.uid;
    notif = alerts;
    demoPlan = storedDemo;
    svc = ws = bk = 0;
    scanRes = {};
    sel = vehicles.indexWhere((m) => m['id'] == selected);
    if (sel < 0) sel = 0;
    saved.clear();
    for (final m in vehicles) { saved[m['id']] = jsonEncode(m); }
    issue = null;
    dirty = false;
  }

  void upd() {
    if (owner != null) {
      dirty = true;
      if (!busy) {
        busy = true;
        pending = flush();
      }
    }
    notifyListeners();
  }

  Future<void> flush() async {
    try {
      while (dirty) {
        dirty = false;
        issue = null;
        final db = FirebaseFirestore.instance;
        if (owner == null || FirebaseAuth.instance.currentUser?.uid != owner) {
          throw StateError('Session changed');
        }
        final ref = db.collection('users').doc(owner);
        final batch = db.batch();
        final changed = <String,String>{};
        for (final vehicle in vehicles) {
          final id = vehicle['id'] as String;
          final snapshot = jsonEncode(vehicle);
          if (saved[id] == snapshot) continue;
          changed[id] = snapshot;
          batch.set(ref.collection('vehicles').doc(id), Map<String,dynamic>.from(jsonDecode(snapshot)));
        }
        batch.set(ref, {
          'notifications': notif,
          if (vehicles.isNotEmpty) 'activeVehicleId': v['id'],
        }, SetOptions(merge:true));
        await batch.commit();
        saved.addAll(changed);
      }
    } catch (e) {
      issue = e is FirebaseException ? e.code : e.runtimeType.toString();
      debugPrint('PitStop save failed: $issue');
      dirty = true;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  List<DateTime> get periods {
    final now = DateTime.now();
    return List.generate(6, (i) => DateTime(now.year, now.month - 5 + i));
  }
  List<String> get months => periods.map((d) => mo[d.month-1]).toList();
  num sum(DateTime month, [String? category]) => expenses.where((e) {
    final day = parseDay(e['d']);
    return day.month == month.month && day.year == month.year &&
        (category == null || category == e['c']);
  }).fold<num>(0, (a,e) => a + (e['a'] as num));
  List<num> get monthly => periods.map((d) => sum(d)).toList();
  num get total => sum(DateTime.now());
  num cat(String c) => sum(DateTime.now(), c);
  Map? get next {
    final list = reminders.where((r) => r['done'] != true).toList()
      ..sort((a,b) => parseDay(a['d']).compareTo(parseDay(b['d'])));
    return list.isEmpty ? null : list.first;
  }
  final workshops = <Map<String,dynamic>>[];

}

DateTime parseDay(String value) {
  final parts = value.split(' ');
  return DateTime(int.parse(parts[2]), mo.indexOf(parts[1])+1, int.parse(parts[0]));
}

final S = AppState();

class Pg extends StatelessWidget {
  final String title;
  final List<Widget> Function() kids;
  final List<Widget>? actions;
  final Widget? fab;
  final bool nav;
  const Pg(this.title, this.kids, {super.key, this.actions, this.fab, this.nav = false});
  @override
  Widget build(BuildContext c) => Scaffold(
    backgroundColor:Theme.of(c).scaffoldBackgroundColor,
    floatingActionButton: fab,
    appBar: title.isEmpty
        ? null
        : AppBar(
        title: PitText(title, style: const TextStyle(color: navy, fontWeight: FontWeight.w800)),
        backgroundColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0, foregroundColor: accentInk(c), actions: actions),
    body: ListenableBuilder(
      listenable: S,
      builder: (_, __) => ListView(
        padding: EdgeInsets.fromLTRB(20, title.isEmpty ? MediaQuery.of(c).padding.top + 12 : 4, 20, nav || fab != null ? 120 : 40),
        children: [
          if (S.owner == null) const PitText('Guest mode • Changes are temporary'),
          if (S.busy) const LinearProgressIndicator(),
          if (S.issue != null) TextButton(onPressed: S.upd,
              child: PitText('Not saved (${S.issue}). Tap to retry', style: const TextStyle(color: red))),
          ...kids(),
        ],
      ),
    ),
  );
}

class Card2 extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final Gradient? g;
  const Card2(this.child, {super.key, this.onTap, this.color, this.g});
  @override
  Widget build(BuildContext c) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 500),
    curve: Curves.easeOut,
    builder: (_, t, ch) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 22 * (1 - t)), child: ch)),
    child: Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: g == null ? (nightMode(c) && color != navy ? panelColor(c) : (color ?? Colors.white)) : null,
            gradient: g,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: navy.withOpacity(.09), blurRadius: 20, offset: const Offset(0, 8))],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: onTap,
            child: Padding(padding: const EdgeInsets.all(16), child: SizedBox(width: double.infinity, child: child)),
          ),
        ),
      ),
    ),
  );
}

class Btn extends StatelessWidget {
  final String t;
  final VoidCallback f;
  final bool out;
  final IconData? i;
  const Btn(this.t, this.f, {super.key, this.out = false, this.i});
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: GestureDetector(
      onTap: f,
      child: Container(
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: out ? null : grad,
          color: out ? panelColor(c) : null,
          border: out ? Border.all(color: navy.withOpacity(.2)) : null,
          borderRadius: BorderRadius.circular(18),
          boxShadow: out ? null : [BoxShadow(color: navy.withOpacity(.3), blurRadius: 16, offset: const Offset(0, 8))],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (i != null) ...[Icon(i, color: out ? accentInk(c) : Colors.white, size: 20), const SizedBox(width: 8)],
          PitText(t, style: TextStyle(color: out ? accentInk(c) : Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
        ]),
      ),
    ),
  );
}

class Fld extends StatelessWidget {
  final String l;
  final TextEditingController? c;
  final String? h;
  final bool ob;
  final TextInputType? k;
  final int lines;
  const Fld(this.l, {super.key, this.c, this.h, this.ob = false, this.k, this.lines = 1});
  @override
  Widget build(BuildContext ctx) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      PitText(l, style: const TextStyle(fontWeight: FontWeight.w700, color: ink, fontSize: 13)),
      const SizedBox(height: 6),
      TextField(controller: c, obscureText: ob, keyboardType: k, maxLines: lines, decoration: InputDecoration(hintText: h==null?null:localLabel(ctx,h!))),
    ]),
  );
}

class Dd extends StatelessWidget {
  final String l, v;
  final List<String> items;
  final ValueChanged<String> f;
  const Dd(this.l, this.v, this.items, this.f, {super.key});
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      PitText(l, style: const TextStyle(fontWeight: FontWeight.w700, color: ink, fontSize: 13)),
      const SizedBox(height: 6),
      DropdownButtonFormField<String>(
        value: v,
        items: items.map((e) => DropdownMenuItem(value: e, child: PitText(e))).toList(),
        onChanged: (x) => f(x!),
      ),
    ]),
  );
}

class Tag extends StatelessWidget {
  final String t;
  final Color c;
  const Tag(this.t, this.c, {super.key});
  @override
  Widget build(BuildContext x) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: c.withOpacity(.15), borderRadius: BorderRadius.circular(20)),
    child: PitText(t, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w800)),
  );
}

class Head extends StatelessWidget {
  final String t, s;
  const Head(this.t, this.s, {super.key});
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.only(bottom: 18, top: 4),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      PitText(t, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: navy, height: 1.1)),
      const SizedBox(height: 6),
      PitText(s, style: const TextStyle(color: mute, fontSize: 14)),
    ]),
  );
}

class IBox extends StatelessWidget {
  final IconData i;
  final Color c;
  const IBox(this.i, {super.key, this.c = navy});
  @override
  Widget build(BuildContext x) => Container(
    width: 46, height: 46,
    decoration: BoxDecoration(color: c.withOpacity(.12), borderRadius: BorderRadius.circular(14)),
    child: Icon(i, color: c==navy?accentInk(x):c),
  );
}

class Bars extends StatelessWidget {
  final List<num> v;
  final List<String> l;
  final bool dark;
  const Bars(this.v, this.l, {super.key, this.dark = false});
  @override
  Widget build(BuildContext c) {
    final m = v.reduce((a, b) => a > b ? a : b);
    return SizedBox(
      height: 130,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < v.length; i++)
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: m == 0 ? 0.0 : v[i] / m * 90),
                duration: Duration(milliseconds: 600 + i * 120),
                curve: Curves.easeOutBack,
                builder: (_, h, __) => Container(
                  height: h < 0 ? 0 : h,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: i == v.length - 1 ? (dark || nightMode(c) ? teal : navy) : (dark || nightMode(c) ? Colors.white38 : navy.withOpacity(.25)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              PitText(l[i], style: TextStyle(fontSize: 11, color: dark ? Colors.white70 : mute)),
            ]),
          ),
      ]),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellS();
}

class _ShellS extends State<Shell> {
  int i = 0;
  @override
  Widget build(BuildContext c) {
    const items = [
      [Icons.home_rounded, 'Home'], [Icons.directions_car_filled, 'Garage'],
      [Icons.qr_code_scanner_rounded, 'Scan'], [Icons.person_rounded, 'Profile'],
    ];
    return Scaffold(
      extendBody: true,
      body: ListenableBuilder(listenable: S, builder: (_, __) => S.vehicles.isEmpty
          ? Pg('', nav: true, () => [
              Head('Welcome, ${S.user}', 'Add your first car or bike to get started.'),
              pic('empty', h: 175),
              Btn('Add Vehicle', () => go(c, '/addvehicle'), i: Icons.add),
              Btn('Settings', () => go(c, '/settings'), out: true),
            ])
          : IndexedStack(index: i, children: const [HomeScr(), GarageScr(tab: true), ScanHistoryScr(tab: true), ProfileScr(tab: true)])),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            gradient: grad, borderRadius: BorderRadius.circular(30),
            boxShadow: [BoxShadow(color: navy.withOpacity(.4), blurRadius: 24, offset: const Offset(0, 10))],
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            for (var k = 0; k < 4; k++)
              GestureDetector(
                onTap: () => setState(() => i = k),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(color: i == k ? (nightMode(c)?panelColor(c):sky) : Colors.transparent, borderRadius: BorderRadius.circular(24)),
                  child: Row(children: [
                    Icon(items[k][0] as IconData, color: i == k ? accentInk(c) : Colors.white70),
                    if (i == k) ...[const SizedBox(width: 6), PitText(items[k][1] as String, style: const TextStyle(color: navy, fontWeight: FontWeight.w800))],
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
