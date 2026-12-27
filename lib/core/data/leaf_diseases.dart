import 'package:flutter/material.dart';

/// Offline reference content for the AI Leaf Scan module (Module 8).
///
/// The on-device analyser returns one of these [key]s and the screens look up
/// the matching name, description and treatment here. All text is available in
/// English and Urdu so a diagnosis reads correctly in either language.
class LeafDisease {
  final String key;
  final String nameEn;
  final String nameUr;
  final String descEn;
  final String descUr;
  final List<String> treatmentEn;
  final List<String> treatmentUr;
  final Color color;

  const LeafDisease({
    required this.key,
    required this.nameEn,
    required this.nameUr,
    required this.descEn,
    required this.descUr,
    required this.treatmentEn,
    required this.treatmentUr,
    required this.color,
  });

  String name(bool urdu) => urdu ? nameUr : nameEn;
  String description(bool urdu) => urdu ? descUr : descEn;
  List<String> treatment(bool urdu) => urdu ? treatmentUr : treatmentEn;
}

class LeafDiseases {
  static LeafDisease byKey(String key) =>
      all.firstWhere((d) => d.key == key, orElse: () => unknown);

  static const LeafDisease healthy = LeafDisease(
    key: 'healthy',
    nameEn: 'Healthy leaf',
    nameUr: 'صحت مند پتہ',
    descEn: 'No disease was detected on this leaf. The colour is even and '
        'there are no spots, blotches or powdery patches.',
    descUr: 'اس پتے پر کوئی بیماری نہیں پائی گئی۔ رنگ یکساں ہے اور کوئی دھبہ، '
        'جھلک یا سفید تہہ موجود نہیں۔',
    treatmentEn: [
      'Keep up your normal irrigation and fertiliser schedule.',
      'Walk the field every few days and check the undersides of leaves.',
      'Remove any fallen or infected leaves so disease cannot spread.',
    ],
    treatmentUr: [
      'اپنی معمول کی آبپاشی اور کھاد کا شیڈول جاری رکھیں۔',
      'ہر چند دن بعد کھیت کا معائنہ کریں اور پتوں کے نیچے بھی دیکھیں۔',
      'گرے ہوئے یا متاثرہ پتے ہٹا دیں تاکہ بیماری نہ پھیلے۔',
    ],
    color: Color(0xFF2E7D32),
  );

  static const LeafDisease leafSpot = LeafDisease(
    key: 'leaf_spot',
    nameEn: 'Leaf spot',
    nameUr: 'پتوں کے دھبے',
    descEn: 'Small dark or brown spots scattered across the leaf. Usually a '
        'fungal infection that spreads in warm, humid weather.',
    descUr: 'پتے پر چھوٹے گہرے یا بھورے دھبے بکھرے ہوئے ہیں۔ عموماً یہ ایک '
        'پھپھوندی کا حملہ ہے جو گرم اور مرطوب موسم میں پھیلتا ہے۔',
    treatmentEn: [
      'Spray a recommended fungicide (e.g. Mancozeb or a copper spray).',
      'Repeat the spray after 10–14 days if spots keep appearing.',
      'Avoid overhead watering in the evening; keep leaves dry.',
      'Remove and destroy the worst affected leaves.',
    ],
    treatmentUr: [
      'تجویز کردہ پھپھوندی کش دوا چھڑکیں (مثلاً مینکوزیب یا کاپر اسپرے)۔',
      'اگر دھبے پھر نظر آئیں تو 10 سے 14 دن بعد دوبارہ چھڑکاؤ کریں۔',
      'شام کو اوپر سے پانی نہ دیں؛ پتے خشک رکھیں۔',
      'سب سے زیادہ متاثرہ پتے کاٹ کر تلف کر دیں۔',
    ],
    color: Color(0xFF6D4C41),
  );

  static const LeafDisease blight = LeafDisease(
    key: 'blight',
    nameEn: 'Blight',
    nameUr: 'جھلساؤ (بلائٹ)',
    descEn: 'Large brown, dead patches spreading over the leaf. Blight can '
        'move fast and destroy a crop, especially in cool wet periods.',
    descUr:
        'پتے پر بڑے بھورے اور مردہ دھبے پھیل رہے ہیں۔ بلائٹ تیزی سے پھیل کر '
        'فصل کو تباہ کر سکتا ہے، خاص طور پر سرد اور مرطوب موسم میں۔',
    treatmentEn: [
      'Spray a protective fungicide for blight straight away.',
      'Remove and burn affected plants; do not leave them in the field.',
      'Improve drainage and avoid watering late in the day.',
      'Rotate to a non-host crop next season.',
    ],
    treatmentUr: [
      'بلائٹ کے لیے فوراً حفاظتی پھپھوندی کش دوا چھڑکیں۔',
      'متاثرہ پودے اکھاڑ کر جلا دیں؛ کھیت میں نہ چھوڑیں۔',
      'نکاس بہتر کریں اور دیر سے پانی دینے سے گریز کریں۔',
      'اگلی فصل میں غیر متاثرہ فصل کاشت کریں۔',
    ],
    color: Color(0xFF4E342E),
  );

  static const LeafDisease rust = LeafDisease(
    key: 'rust',
    nameEn: 'Rust',
    nameUr: 'زنگ',
    descEn: 'Orange or yellow-brown powdery pustules on the leaf surface. '
        'Rust spreads by wind and can reduce yield quickly.',
    descUr: 'پتے کی سطح پر نارنجی یا زرد بھورے پاؤڈر جیسے ابھار۔ زنگ ہوا سے '
        'پھیلتی ہے اور جلد پیداوار کم کر سکتی ہے۔',
    treatmentEn: [
      'Apply a rust-specific fungicide as soon as pustules appear.',
      'Choose rust-resistant varieties next time you sow.',
      'Spray again after 14 days if new pustules form.',
      'Avoid excess nitrogen fertiliser, which favours rust.',
    ],
    treatmentUr: [
      'ابھار نظر آنے ہی زنگ کے لیے مخصوص دوا لگائیں۔',
      'اگلی بار کاشت کے وقت زنگ سے محفوظ اقسام منتخب کریں۔',
      'اگر نئے ابھار بنیں تو 14 دن بعد دوبارہ چھڑکیں۔',
      'نائٹروجن کھاد زیادہ نہ دیں، یہ زنگ کو بڑھاتی ہے۔',
    ],
    color: Color(0xFFEF6C00),
  );

  static const LeafDisease mildew = LeafDisease(
    key: 'mildew',
    nameEn: 'Powdery mildew',
    nameUr: 'سفید پھپھوندی',
    descEn: 'A white or grey powdery coating on the leaf. It thrives when '
        'nights are cool and days are warm and humid.',
    descUr: 'پتے پر سفید یا سرمئی پاؤڈر جیسی تہہ۔ یہ اس وقت بڑھتی ہے جب راتیں '
        'ٹھنڈی اور دن گرم و مرطوب ہوں۔',
    treatmentEn: [
      'Spray sulphur or a recommended mildew fungicide.',
      'Improve air flow by spacing plants and controlling weeds.',
      'Water at the base, not over the leaves.',
      'Repeat the spray every 7–10 days if needed.',
    ],
    treatmentUr: [
      'گندھک یا تجویز کردہ پھپھوندی کش دوا چھڑکیں۔',
      'پودوں میں فاصلہ رکھ کر اور جڑی بوٹیاں صاف کر کے ہوا کا گزر بہتر کریں۔',
      'پانی جڑ میں دیں، پتوں پر نہیں۔',
      'ضرورت پڑنے پر ہر 7 سے 10 دن بعد چھڑکاؤ دہرائیں۔',
    ],
    color: Color(0xFF9E9E9E),
  );

  static const LeafDisease deficiency = LeafDisease(
    key: 'deficiency',
    nameEn: 'Nutrient deficiency',
    nameUr: 'غذائی کمی',
    descEn: 'The leaf is turning pale yellow, often with green veins still '
        'visible. Usually a lack of nitrogen or iron in the soil.',
    descUr:
        'پتہ ہلکا پیلا پڑ رہا ہے اور عموماً رگیں اب بھی سبز دکھائی دیتی ہیں۔ '
        'عام طور پر مٹی میں نائٹروجن یا لوہے کی کمی ہوتی ہے۔',
    treatmentEn: [
      'Apply a nitrogen fertiliser (urea) in a split dose.',
      'For iron, spray a chelated iron or ferrous sulphate solution.',
      'Test the soil so you add only what is missing.',
      'Mix in well-rotted manure or compost.',
    ],
    treatmentUr: [
      'نائٹروجن کھاد (یوریا) حصوں میں تقسیم کر کے ڈالیں۔',
      'لوہے کے لیے آئرن چیلیٹ یا فیرس سلفیٹ کا محلول چھڑکیں۔',
      'مٹی کی جانچ کروائیں تاکہ صرف کمی والا غذائیت ڈالیں۔',
      'اچھی طرح گلے ہوئے گوبر یا کمپوسٹ ملا دیں۔',
    ],
    color: Color(0xFFFBC02D),
  );

  static const LeafDisease pest = LeafDisease(
    key: 'pest',
    nameEn: 'Possible pest damage',
    nameUr: 'کیڑوں کا ممکنہ نقصان',
    descEn: 'Irregular holes, chewed edges or sticky patches suggest an '
        'insect pest rather than a disease.',
    descUr: 'بےترتیب سوراخ، کٹے کنارے یا چپچپے دھبے بتاتے ہیں کہ یہ بیماری '
        'کی بجائے کیڑے مکوڑے کا نقصان ہے۔',
    treatmentEn: [
      'Look for the insect (early morning or evening) under the leaves.',
      'Hand-pick or wash off pests where the crop is small.',
      'Use a recommended insecticide if the attack is heavy.',
      'Encourage natural enemies like ladybirds and spiders.',
    ],
    treatmentUr: [
      'صبح سویرے یا شام کو پتوں کے نیچے کیڑا تلاش کریں۔',
      'چھوٹی فصل میں کیڑے ہاتھ سے پکڑ کر یا دھو کر ہٹا دیں۔',
      'حملہ زیادہ ہو تو تجویز کردہ کیڑے مار دوا استعمال کریں۔',
      'بھونڈی اور مکڑی جیسے مفید کیڑوں کو بڑھنے دیں۔',
    ],
    color: Color(0xFF8D6E63),
  );

  static const LeafDisease notALeaf = LeafDisease(
    key: 'not_a_leaf',
    nameEn: 'Not a leaf',
    nameUr: 'یہ پتہ نہیں ہے',
    descEn: 'This picture does not look like a plant leaf, so no diagnosis '
        'was made. Point the camera at a single leaf and fill the frame.',
    descUr: 'یہ تصویر پودے کے پتے کی معلوم نہیں ہوتی، اس لیے کوئی تشخیص نہیں '
        'کی گئی۔ کیمرہ ایک پتے کی طرف کریں اور فریم بھر دیں۔',
    treatmentEn: [
      'Take a close-up of one leaf, filling most of the frame.',
      'Make sure the leaf is in focus and well lit.',
      'Keep hands, faces and other objects out of the shot.',
    ],
    treatmentUr: [
      'ایک پتے کی قریبی تصویر لیں جو فریم کا بیشتر حصہ بھرے۔',
      'یقینی بنائیں کہ پتہ فوکس میں اور اچھی روشنی میں ہے۔',
      'ہاتھ، چہرے اور دیگر اشیاء تصویر میں نہ آئیں۔',
    ],
    color: Color(0xFF757575),
  );

  static const LeafDisease unknown = LeafDisease(
    key: 'unknown',
    nameEn: 'Could not read the leaf',
    nameUr: 'پتہ پڑھا نہیں جا سکا',
    descEn: 'The photo could not be analysed. Take a clear, close-up picture '
        'of a single leaf in good daylight and try again.',
    descUr: 'تصویر کا تجزیہ نہیں ہو سکا۔ دن کی روشنی میں ایک پتے کی صاف اور '
        'قریبی تصویر لیں اور دوبارہ کوشش کریں۔',
    treatmentEn: [
      'Fill the frame with a single leaf.',
      'Use natural daylight and avoid shadows.',
      'Hold steady so the photo is not blurred.',
    ],
    treatmentUr: [
      'فریم میں ایک ہی پتہ رکھیں۔',
      'دن کی قدرتی روشنی استعمال کریں اور سائے سے بچیں۔',
      'کیمرہ ساکن رکھیں تاکہ تصویر دھندلی نہ ہو۔',
    ],
    color: Color(0xFF757575),
  );

  static const List<LeafDisease> all = [
    healthy,
    leafSpot,
    blight,
    rust,
    mildew,
    deficiency,
    pest,
    notALeaf,
    unknown,
  ];
}
