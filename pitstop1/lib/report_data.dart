import 'core.dart' show parseDay,mo;

class Spending {
  final List<DateTime> months;
  final List<num> values;
  final List<Map<String,dynamic>> rows=[];
  final categories=<String,num>{'Fuel':0,'Maintenance':0,'Other':0};
  int skipped=0;
  num litres=0;
  Spending(List<Map<String,dynamic>> expenses, DateTime end,int count)
      : months=List.generate(count,(i)=>DateTime(end.year,end.month-count+1+i)),
        values=List<num>.filled(count,0) {
    for(final e in expenses){
      final a=e['a'];
      if(a is! num || !a.isFinite || a<=0 || e['d'] is! String){skipped++;continue;}
      late DateTime day;
      try{day=parseDay(e['d']);}catch(_){skipped++;continue;}
      final i=(day.year-months.first.year)*12+day.month-months.first.month;
      if(i<0 || i>=count) continue;
      final category=categories.containsKey(e['c'])?e['c'] as String:'Other';
      values[i]+=a;
      categories[category]=categories[category]!+a;
      final l=e['litres'];
      if(category=='Fuel' && l is num && l.isFinite && l>0) litres+=l;
      rows.add({...e,'c':category});
    }
    rows.sort((a,b)=>parseDay(b['d']).compareTo(parseDay(a['d'])));
  }
  num get total=>values.fold<num>(0,(a,b)=>a+b);
  num get average=>total/months.length;
  String label(DateTime d)=>'${mo[d.month-1]} ${d.year}';
  String get period=>months.length==1?label(months.last):'${label(months.first)} - ${label(months.last)}';
}
