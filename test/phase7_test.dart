import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/data/leaf_diseases.dart';
import 'package:cropbook/core/utils/leaf_analyzer.dart';
import 'package:cropbook/core/utils/leaf_model.dart';
import 'package:cropbook/core/utils/scan_store.dart';

const _phone = '3001234567';

img.Image _solid(int r, int g, int b, {int size = 64}) {
  final image = img.Image(width: size, height: size);
  img.fill(image, color: img.ColorRgb8(r, g, b));
  return image;
}

/// An image that is mostly [base] with a band of [spot] pixels so the colour
/// ratios are predictable.
img.Image _withBand(
  List<int> base,
  List<int> spot,
  double spotFraction, {
  int size = 100,
}) {
  final image = img.Image(width: size, height: size);
  final spotRows = (size * spotFraction).round();
  for (var y = 0; y < size; y++) {
    final color = y < spotRows ? spot : base;
    for (var x = 0; x < size; x++) {
      image.setPixelRgb(x, y, color[0], color[1], color[2]);
    }
  }
  return image;
}

class _FakeModel implements LeafModelRunner {
  final LeafDiagnosis? result;
  _FakeModel(this.result);

  @override
  Future<LeafDiagnosis?> classify(img.Image image) async => result;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': _phone});
    LeafAnalyzer.model = null;
  });

  tearDown(() {
    LeafAnalyzer.model = null;
  });

  group('LeafAnalyzer colour engine', () {
    test('a green leaf is healthy', () async {
      final d = await LeafAnalyzer.analyzeImage(_solid(34, 139, 34));
      expect(d.key, 'healthy');
      expect(d.severity, 'none');
      expect(d.confidence, greaterThan(0.5));
      expect(d.confidence, lessThanOrEqualTo(1.0));
    });

    test('a powdery white leaf is mildew', () async {
      final d = await LeafAnalyzer.analyzeImage(
        _withBand([34, 139, 34], [240, 240, 240], 0.4),
      );
      expect(d.key, 'mildew');
    });

    test('a yellowing leaf is a nutrient deficiency', () async {
      final d = await LeafAnalyzer.analyzeImage(
        _withBand([34, 139, 34], [230, 220, 60], 0.4),
      );
      expect(d.key, 'deficiency');
    });

    test('orange pustules are rust', () async {
      final d = await LeafAnalyzer.analyzeImage(
        _withBand([34, 139, 34], [210, 120, 40], 0.3),
      );
      expect(d.key, 'rust');
    });

    test('large dead patches are blight', () async {
      final d = await LeafAnalyzer.analyzeImage(
        _withBand([34, 139, 34], [100, 60, 30], 0.35),
      );
      expect(d.key, 'blight');
      expect(d.severity, isNot('none'));
    });

    test('small dark spots are leaf spot', () async {
      final d = await LeafAnalyzer.analyzeImage(
        _withBand([34, 139, 34], [22, 22, 22], 0.2),
      );
      expect(d.key, 'leaf_spot');
      expect(d.severity, anyOf('low', 'moderate'));
    });

    test('a non-leaf photo is rejected', () async {
      // Skin, a grey wall, sky and soil should not be read as a leaf.
      expect((await LeafAnalyzer.analyzeImage(_solid(200, 150, 120))).key,
          'not_a_leaf');
      expect((await LeafAnalyzer.analyzeImage(_solid(128, 128, 128))).key,
          'not_a_leaf');
      expect((await LeafAnalyzer.analyzeImage(_solid(100, 150, 240))).key,
          'not_a_leaf');
      expect((await LeafAnalyzer.analyzeImage(_solid(120, 90, 60))).key,
          'not_a_leaf');
    });

    test('a mostly dead brown leaf is still accepted', () async {
      final d = await LeafAnalyzer.analyzeImage(
        _withBand([34, 139, 34], [100, 60, 30], 0.9),
      );
      expect(d.key, isNot('not_a_leaf'));
    });

    test('undecodable bytes return unknown', () async {
      final d = await LeafAnalyzer.analyzeBytes(
        Uint8List.fromList(List.generate(32, (i) => (i * 7) % 251)),
      );
      expect(d.key, 'unknown');
      expect(d.confidence, 0);
    });

    test('missing file returns unknown', () async {
      final d = await LeafAnalyzer.analyzeFile('does/not/exist.jpg');
      expect(d.key, 'unknown');
    });

    test('severity rises with the affected area', () async {
      final low = await LeafAnalyzer.analyzeImage(
        _withBand([34, 139, 34], [100, 60, 30], 0.32),
      );
      final high = await LeafAnalyzer.analyzeImage(
        _withBand([34, 139, 34], [100, 60, 30], 0.9),
      );
      expect(_rank(high.severity), greaterThanOrEqualTo(_rank(low.severity)));
      expect(high.severity, anyOf('moderate', 'high'));
    });
  });

  group('LeafAnalyzer model hook', () {
    test('uses the injected model result when present', () async {
      LeafAnalyzer.model = _FakeModel(
        const LeafDiagnosis(
          key: 'rust',
          confidence: 0.91,
          severity: 'moderate',
          fromModel: true,
        ),
      );
      final d = await LeafAnalyzer.analyzeImage(_solid(34, 139, 34));
      expect(d.key, 'rust');
      expect(d.fromModel, isTrue);
      expect(d.confidence, 0.91);
    });

    test('falls back to the colour engine when the model returns null',
        () async {
      LeafAnalyzer.model = _FakeModel(null);
      final d = await LeafAnalyzer.analyzeImage(_solid(34, 139, 34));
      expect(d.key, 'healthy');
      expect(d.fromModel, isFalse);
    });

    test('the leaf gate rejects non-leaves before the model runs', () async {
      LeafAnalyzer.model = _FakeModel(
        const LeafDiagnosis(
          key: 'rust',
          confidence: 0.95,
          severity: 'moderate',
          fromModel: true,
        ),
      );
      final d = await LeafAnalyzer.analyzeImage(_solid(200, 150, 120));
      expect(d.key, 'not_a_leaf');
      expect(d.fromModel, isFalse);
    });
  });

  group('TfliteLeafModel class mapping', () {
    test('maps PlantVillage classes to advice categories', () {
      expect(TfliteLeafModel.mapKey('apple apple scab'), 'leaf_spot');
      expect(TfliteLeafModel.mapKey('apple cedar apple rust'), 'rust');
      expect(
          TfliteLeafModel.mapKey('corn maize northern leaf blight'), 'blight');
      expect(TfliteLeafModel.mapKey('squash powdery mildew'), 'mildew');
      expect(TfliteLeafModel.mapKey('tomato leaf mold'), 'mildew');
      expect(TfliteLeafModel.mapKey('tomato tomato yellow leaf curl virus'),
          'deficiency');
      expect(TfliteLeafModel.mapKey('orange haunglongbing citrus greening'),
          'deficiency');
      expect(
          TfliteLeafModel.mapKey('tomato spider mites two spotted spider mite'),
          'pest');
      expect(TfliteLeafModel.mapKey('potato healthy'), 'healthy');
      expect(TfliteLeafModel.mapKey('grape black rot'), 'leaf_spot');
      expect(TfliteLeafModel.mapKey('strawberry leaf scorch'), 'blight');
      expect(TfliteLeafModel.mapKey('peach bacterial spot'), 'leaf_spot');
    });

    test('severity reflects the category', () {
      expect(TfliteLeafModel.severityFor('healthy'), 'none');
      expect(TfliteLeafModel.severityFor('blight'), 'high');
      expect(TfliteLeafModel.severityFor('rust'), 'moderate');
      expect(TfliteLeafModel.severityFor('mildew'), 'moderate');
      expect(TfliteLeafModel.severityFor('leaf_spot'), 'low');
    });
  });

  group('LeafDiseases catalog', () {
    test('every analyser label has bilingual content', () {
      for (final key in [
        'healthy',
        'leaf_spot',
        'blight',
        'rust',
        'mildew',
        'deficiency',
        'pest',
        'not_a_leaf',
        'unknown',
      ]) {
        final d = LeafDiseases.byKey(key);
        expect(d.key, key);
        expect(d.nameEn.isNotEmpty, isTrue);
        expect(d.nameUr.isNotEmpty, isTrue);
        expect(d.description(true).isNotEmpty, isTrue);
        expect(d.treatment(true).isNotEmpty, isTrue);
      }
    });

    test('unknown key falls back to the unknown disease', () {
      expect(LeafDiseases.byKey('nonsense').key, 'unknown');
    });
  });

  group('ScanStore', () {
    test('add stores a record and returns it with an id', () async {
      final r = await ScanStore.add(
        imagePath: '/tmp/leaf.jpg',
        diseaseKey: 'leaf_spot',
        confidence: 0.72,
        severity: 'low',
        fieldName: 'North Field',
        note: 'spread quickly',
      );

      expect(r.id.isNotEmpty, isTrue);
      final list = await ScanStore.load();
      expect(list, hasLength(1));
      expect(list.first.diseaseKey, 'leaf_spot');
      expect(list.first.fieldName, 'North Field');
    });

    test('getById and delete work', () async {
      final r = await ScanStore.add(
        imagePath: '/tmp/a.jpg',
        diseaseKey: 'healthy',
        confidence: 0.8,
        severity: 'none',
      );
      final found = await ScanStore.getById(r.id);
      expect(found?.id, r.id);

      await ScanStore.delete(r.id);
      expect(await ScanStore.load(), isEmpty);
    });

    test('sorted returns newest first', () async {
      await ScanStore.add(
        imagePath: '/tmp/old.jpg',
        diseaseKey: 'rust',
        confidence: 0.6,
        severity: 'low',
        date: DateTime(2026, 1, 5),
      );
      await ScanStore.add(
        imagePath: '/tmp/new.jpg',
        diseaseKey: 'healthy',
        confidence: 0.9,
        severity: 'none',
        date: DateTime(2026, 3, 20),
      );

      final sorted = await ScanStore.sorted();
      expect(sorted.first.imagePath, '/tmp/new.jpg');
      expect(sorted.last.imagePath, '/tmp/old.jpg');
    });

    test('diseasedCount ignores healthy and unknown', () async {
      await ScanStore.add(
          imagePath: 'a',
          diseaseKey: 'healthy',
          confidence: 0.9,
          severity: 'none');
      await ScanStore.add(
          imagePath: 'b',
          diseaseKey: 'blight',
          confidence: 0.9,
          severity: 'high');
      await ScanStore.add(
          imagePath: 'c',
          diseaseKey: 'unknown',
          confidence: 0,
          severity: 'none');

      expect(await ScanStore.diseasedCount(), 1);
    });

    test('stores and reloads the model label', () async {
      final r = await ScanStore.add(
        imagePath: '/tmp/leaf.jpg',
        diseaseKey: 'blight',
        confidence: 0.88,
        severity: 'high',
        label: 'potato late blight',
      );
      final found = await ScanStore.getById(r.id);
      expect(found?.label, 'potato late blight');
    });

    test('update changes the field and note', () async {
      final r = await ScanStore.add(
        imagePath: 'a',
        diseaseKey: 'rust',
        confidence: 0.7,
        severity: 'moderate',
      );
      await ScanStore.update(r.copyWith(fieldName: 'East', note: 'check'));
      final found = await ScanStore.getById(r.id);
      expect(found?.fieldName, 'East');
      expect(found?.note, 'check');
    });
  });
}

int _rank(String severity) {
  switch (severity) {
    case 'high':
      return 3;
    case 'moderate':
      return 2;
    case 'low':
      return 1;
    default:
      return 0;
  }
}
