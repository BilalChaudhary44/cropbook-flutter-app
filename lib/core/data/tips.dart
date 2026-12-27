/// Offline farming tips used by the dashboard "Tip of the Day" and the
/// dedicated Tips screen.
///
/// Tips are written for Pakistani farmers and are available in English and
/// Urdu. The list is data-only so it can grow without touching any UI.
class FarmTip {
  final String title;
  final String body;
  final String category; // irrigation | fertilizer | pest | soil | general
  final String titleUr;
  final String bodyUr;

  const FarmTip({
    required this.title,
    required this.body,
    required this.category,
    this.titleUr = '',
    this.bodyUr = '',
  });

  String titleFor(bool urdu) => urdu && titleUr.isNotEmpty ? titleUr : title;
  String bodyFor(bool urdu) => urdu && bodyUr.isNotEmpty ? bodyUr : body;
}

class Tips {
  /// Categories in display order. 'all' is handled by the UI separately.
  static const List<String> categories = [
    'irrigation',
    'fertilizer',
    'pest',
    'soil',
    'general',
  ];

  /// Returns the tip for today. The tip rotates once per day so the farmer
  /// sees fresh advice but gets a stable value while the app is open.
  static FarmTip today() {
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
    final index = dayOfYear % all.length;
    return all[index];
  }

  static List<FarmTip> byCategory(String category) {
    if (category == 'all') return all;
    return all.where((t) => t.category == category).toList();
  }

  static const List<FarmTip> all = [
    FarmTip(
      category: 'irrigation',
      title: 'Irrigate early in the morning',
      titleUr: 'صبح سویرے آبپاشی کریں',
      body: 'Watering before 9am reduces evaporation loss and keeps the '
          'soil cool through the hot part of the day.',
      bodyUr: 'صبح 9 بجے سے پہلے پانی دینے سے بخارات کم ہوتے ہیں اور دن بھر '
          'مٹی ٹھنڈی رہتی ہے۔',
    ),
    FarmTip(
      category: 'soil',
      title: 'Test your soil before fertilizing',
      titleUr: 'کھاد ڈالنے سے پہلے مٹی کا ٹیسٹ کرائیں',
      body: 'A soil test tells you exactly which nutrients are missing, so '
          'you buy only the fertilizer your crop needs and save money.',
      bodyUr: 'مٹی کا ٹیسٹ بتاتا ہے کہ کون سے غذائی اجزاء کم ہیں، تاکہ آپ '
          'صرف ضروری کھاد خریدیں اور پیسے بچائیں۔',
    ),
    FarmTip(
      category: 'pest',
      title: 'Never spray on a windy day',
      titleUr: 'تیز ہوا میں سپرے نہ کریں',
      body: 'Wind above 15 km/h blows the spray away from the leaves. '
          'Spray in calm weather, ideally in the morning or late evening.',
      bodyUr: '15 کلومیٹر فی گھنٹہ سے تیز ہوا سپرے کو پتوں سے اڑا دیتی ہے۔ '
          'پرسکون موسم میں، صبح یا شام کو سپرے کریں۔',
    ),
    FarmTip(
      category: 'soil',
      title: 'Rotate your crops',
      titleUr: 'فصلیں بدل بدل کر بوئیں',
      body: 'Growing the same crop every year builds up pests and drains '
          'the same nutrients. Rotate cereals with legumes to keep the soil '
          'healthy.',
      bodyUr: 'ہر سال ایک ہی فصل اگانے سے کیڑے بڑھتے اور ایک ہی غذائیت ختم '
          'ہوتی ہے۔ اناج کے ساتھ دالوں کی فصل بدلیں۔',
    ),
    FarmTip(
      category: 'pest',
      title: 'Watch the humidity for fungus',
      titleUr: 'نمی سے پھپھوندی کا خطرہ دیکھیں',
      body: 'High humidity and warm nights favour fungal disease. Inspect '
          'the lower leaves regularly and remove infected plants early.',
      bodyUr: 'زیادہ نمی اور گرم راتیں پھپھوندی بڑھاتی ہیں۔ نیچے کے پتے '
          'بار بار دیکھیں اور متاثر پودے فوراً ہٹائیں۔',
    ),
    FarmTip(
      category: 'fertilizer',
      title: 'Split your fertilizer doses',
      titleUr: 'کھاد کو حصوں میں ڈالیں',
      body: 'Apply nitrogen in two or three splits instead of one big dose. '
          'The crop uses it better and less is lost to rain or leaching.',
      bodyUr: 'نائٹروجن ایک بڑی مقدار کے بجائے دو یا تین حصوں میں ڈالیں۔ '
          'فصل اسے بہتر استعمال کرتی ہے اور بارش سے کم ضائع ہوتی ہے۔',
    ),
    FarmTip(
      category: 'general',
      title: 'Use certified seed',
      titleUr: 'تصدیق شدہ بیج استعمال کریں',
      body: 'Certified seed is cleaner and germinates better than saved '
          'seed. The small extra cost usually pays back in a bigger yield.',
      bodyUr: 'تصدیق شدہ بیج صاف ہوتا ہے اور اچھی طرح اگتا ہے۔ تھوڑا زیادہ '
          'خرچ اچھی پیداوار سے پورا ہو جاتا ہے۔',
    ),
    FarmTip(
      category: 'general',
      title: 'Keep a field diary',
      titleUr: 'کھیت کا ریکارڈ رکھیں',
      body: 'Record every sowing, irrigation and spray in CropBook. '
          'Good records show you where money is won and where it is lost.',
      bodyUr: 'ہر بیجائی، آبپاشی اور سپرے کو کراپ بک میں درج کریں۔ اچھا '
          'ریکارڈ بتاتا ہے کہ نفع کہاں ہوا اور نقصان کہاں۔',
    ),
    FarmTip(
      category: 'irrigation',
      title: 'Mulch to save water',
      titleUr: 'ملچنگ سے پانی بچائیں',
      body: 'A light layer of crop residue between rows keeps moisture in '
          'the soil and reduces how often you need to irrigate.',
      bodyUr: 'قطاروں کے درمیان فصل کی باقیات کی ہلکی تہہ نمی روکے رکھتی ہے '
          'اور آبپاشی کم کرتی ہے۔',
    ),
    FarmTip(
      category: 'irrigation',
      title: 'Inspect fields after rain',
      titleUr: 'بارش کے بعد کھیت دیکھیں',
      body: 'After heavy rain check for standing water. Drain it quickly — '
          'waterlogged roots stop the crop growing and rot easily.',
      bodyUr: 'تیز بارش کے بعد کھڑا پانی دیکھیں۔ فوراً نکالیں — ڈوبی جڑیں '
          'بڑھنا روک دیتی اور گل جاتی ہیں۔',
    ),
    FarmTip(
      category: 'soil',
      title: 'Add organic matter',
      titleUr: 'نامیاتی مادہ شامل کریں',
      body: 'Farm-yard manure and compost improve soil structure and hold '
          'water. Add it well before sowing and mix it into the soil.',
      bodyUr: 'گوبر کی کھاد اور کمپوسٹ مٹی کی بناوٹ بہتر اور نمی روکتی ہے۔ '
          'بیجائی سے کافی پہلے ڈال کر مٹی میں ملائیں۔',
    ),
    FarmTip(
      category: 'general',
      title: 'Harvest at the right moisture',
      titleUr: 'صحیح نمی پر کٹائی کریں',
      body: 'Grain harvested too wet stores poorly and can rot. Check the '
          'moisture before storing so your crop stays safe in the bag.',
      bodyUr: 'زیادہ گیلی فصل ذخیرے میں خراب اور گل سکتی ہے۔ ذخیرہ کرنے سے '
          'پہلے نمی جانچیں تاکہ اناج بوری میں محفوظ رہے۔',
    ),
    FarmTip(
      category: 'fertilizer',
      title: 'Do not over-fertilize',
      titleUr: 'حد سے زیادہ کھاد نہ ڈالیں',
      body: 'Extra fertilizer does not always mean extra yield. Too much '
          'nitrogen makes plants leafy and weak, and wastes money.',
      bodyUr: 'زیادہ کھاد کا مطلب زیادہ پیداوار نہیں۔ زیادہ نائٹروجن پودے کو '
          'پتوں والا اور کمزور بنا کر پیسے ضائع کرتی ہے۔',
    ),
    FarmTip(
      category: 'pest',
      title: 'Scout your field weekly',
      titleUr: 'ہفتے میں ایک بار کھیت کا معائنہ',
      body: 'Walk through the crop once a week and check a few plants for '
          'pests. Catching a problem early makes it far cheaper to control.',
      bodyUr: 'ہفتے میں ایک بار فصل میں چل کر چند پودے کیڑوں کے لیے دیکھیں۔ '
          'شروع میں پکڑا مسئلہ کہیں سستا پڑتا ہے۔',
    ),
    FarmTip(
      category: 'irrigation',
      title: 'Water young plants gently',
      titleUr: 'نئے پودوں کو ہلکا پانی دیں',
      body: 'Young seedlings have shallow roots. Give them light, frequent '
          'waterings instead of one heavy flood that can wash them away.',
      bodyUr: 'نئے پودوں کی جڑیں کم گہری ہوتی ہیں۔ ایک زوردار پانی کے بجائے '
          'ہلکا اور بار بار پانی دیں تاکہ وہ بہہ نہ جائیں۔',
    ),
    FarmTip(
      category: 'general',
      title: 'Store grain off the floor',
      titleUr: 'اناج فرش پر نہ رکھیں',
      body: 'Keep sacks on wooden pallets and away from walls. This keeps '
          'moisture and rats away and protects your stored crop.',
      bodyUr: 'بوریاں لکڑی کے تختوں پر اور دیوار سے دور رکھیں۔ اس سے نمی اور '
          'چوہے دور رہتے ہیں اور اناج محفوظ رہتا ہے۔',
    ),
    FarmTip(
      category: 'fertilizer',
      title: 'Apply fertilizer when soil is moist',
      titleUr: 'نمی والی مٹی میں کھاد ڈالیں',
      body: 'Fertilizer works best when the soil has some moisture. Applying '
          'it on dry soil can burn the roots and hurt the crop.',
      bodyUr: 'مٹی میں کچھ نمی ہو تو کھاد بہتر کام کرتی ہے۔ خشک مٹی پر ڈالنے '
          'سے جڑیں جل سکتی اور فصل کو نقصان ہو سکتا ہے۔',
    ),
    FarmTip(
      category: 'pest',
      title: 'Protect helpful insects',
      titleUr: 'مفید کیڑوں کی حفاظت کریں',
      body: 'Not every insect is a pest. Ladybirds and spiders eat harmful '
          'insects, so spray only when you really need to.',
      bodyUr: 'ہر کیڑا نقصان دہ نہیں۔ لیڈی برڈ اور مکڑیاں نقصان دہ کیڑے کھاتی '
          'ہیں، اس لیے صرف ضرورت پر سپرے کریں۔',
    ),
  ];
}
