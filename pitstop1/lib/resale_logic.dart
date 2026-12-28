import 'dart:math' as math;

const conditions = {'Excellent':1.05,'Good':1.0,'Fair':0.88,'Poor':0.70};
int readValue(String raw,String label,int min,int max){
  final text=raw.trim();
  if(!RegExp(r'^(?:[0-9]+|[0-9]{1,3}(?:,[0-9]{3})+)$').hasMatch(text)){
    throw FormatException('Enter a whole number for $label.');
  }
  final value=int.tryParse(text.replaceAll(',',''));
  if(value==null || value<min || value>max){
    throw FormatException('Check $label ($min to $max).');
  }
  return value;
}

Map<String,dynamic> estimateResale({required int now,required bool bike,
  required String year,required String mileage,required String price,
  required String refYear,required String refKm,required String condition}){
  final y=readValue(year,'model year',1900,now);
  final k=readValue(mileage,'mileage',0,9999999);
  final p=readValue(price,'reference price',100,9999999999);
  final ry=readValue(refYear,'reference year',1900,now);
  final rk=readValue(refKm,'reference mileage',0,9999999);
  if((ry-y).abs()>5) throw const FormatException('Choose a reference within 5 model years.');
  if(!conditions.containsKey(condition)) throw const FormatException('Select a condition.');
  // Illustrative adjustments for a similar good-condition listing.
  final ageRate=bike ? 0.90 : 0.93;
  final mileageStep=bike?5000:10000;
  final ageFactor=math.pow(ageRate,ry-y);
  final kmFactor=1+((rk-k)/mileageStep*.02).clamp(-.20,.20);
  final factor=conditions[condition]!;
  final mid=p*ageFactor*kmFactor*factor;
  return {'year':y,'km':k,'price':p,'refYear':ry,'refKm':rk,'condition':condition,
    'ageFactor':ageFactor,'kmFactor':kmFactor,'conditionFactor':factor,
    'mid':mid.round(),'low':(mid*.92).round(),'high':(mid*1.08).round()};
}
