import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Result of analysing one leaf photo.
class LeafDiagnosis {
  final String key;
  final double confidence;
  final String severity; // none | low | moderate | high
  final bool fromModel;

  /// The exact class the model predicted, e.g. "tomato late blight". Empty
  /// when the offline colour engine produced the result.
  final String label;

  const LeafDiagnosis({
    required this.key,
    required this.confidence,
    required this.severity,
    this.fromModel = false,
    this.label = '',
  });

  Map<String, dynamic> toJson() => {
        'key': key,
        'confidence': confidence,
        'severity': severity,
        'fromModel': fromModel,
        'label': label,
      };

  factory LeafDiagnosis.fromJson(Map<String, dynamic> j) => LeafDiagnosis(
        key: (j['key'] ?? 'unknown').toString(),
        confidence: ((j['confidence'] ?? 0) as num).toDouble(),
        severity: (j['severity'] ?? 'none').toString(),
        fromModel: j['fromModel'] == true,
        label: (j['label'] ?? '').toString(),
      );
}

/// A pluggable on-device classifier (the bundled TFLite model lives in
/// `leaf_model.dart`). Returning `null` tells the analyser to fall back to the
/// offline colour engine.
abstract class LeafModelRunner {
  Future<LeafDiagnosis?> classify(img.Image image);
}

/// On-device leaf analysis.
///
/// The engine works fully offline. It reads the leaf's pixel colours, groups
/// them into healthy/chlorotic/necrotic/powdery buckets and maps the dominant
/// pattern to a likely problem. A trained TFLite model can be plugged in via
/// [model]; when it is missing or fails the colour engine is used.
class LeafAnalyzer {
  /// Optional classifier tried before the offline colour engine.
  static LeafModelRunner? model;

  static Future<LeafDiagnosis> analyzeFile(String path) async {
    final bytes = await _readBytes(path);
    if (bytes == null) {
      return const LeafDiagnosis(
        key: 'unknown',
        confidence: 0,
        severity: 'none',
      );
    }
    return analyzeBytes(bytes);
  }

  static Future<LeafDiagnosis> analyzeBytes(Uint8List bytes) async {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      return const LeafDiagnosis(
        key: 'unknown',
        confidence: 0,
        severity: 'none',
      );
    }
    return analyzeImage(decoded);
  }

  static Future<LeafDiagnosis> analyzeImage(img.Image image) async {
    // Guard against photos that are not leaves at all (a face, a wall, sky,
    // soil). Without this the model would still be forced to name one of its
    // 38 leaf-disease classes.
    if (!_looksLikeLeaf(image)) {
      return const LeafDiagnosis(
        key: 'not_a_leaf',
        confidence: 0,
        severity: 'none',
      );
    }

    final runner = model;
    if (runner != null) {
      try {
        final result = await runner.classify(image);
        if (result != null) return result;
      } catch (_) {
        // A model failure must never block the offline engine.
      }
    }
    return _heuristic(image);
  }

  /// Heuristic check that the photo actually shows a leaf.
  ///
  /// A leaf photo almost always contains a meaningful amount of green (healthy
  /// tissue, veins or background foliage). Skin, walls, sky and soil have
  /// little or none, so a minimum green coverage is required before trusting
  /// the classifier. A brown, fully dead leaf is still accepted when
  /// plant-coloured pixels dominate and at least a little green remains.
  static bool _looksLikeLeaf(img.Image source) {
    final image = img.copyResize(source, width: 96);
    int total = 0;
    int green = 0;
    int plant = 0;

    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final p = image.getPixel(x, y);
        final bucket = _classify(p.r.toInt(), p.g.toInt(), p.b.toInt());
        total++;
        if (bucket == 'green') green++;
        if (bucket == 'green' ||
            bucket == 'yellow' ||
            bucket == 'orange' ||
            bucket == 'brown') {
          plant++;
        }
      }
    }

    if (total == 0) return false;
    final greenRatio = green / total;
    final plantRatio = plant / total;
    return greenRatio >= 0.15 || (plantRatio >= 0.40 && greenRatio >= 0.05);
  }

  // ------------------------------------------------------------------
  // Offline colour engine
  // ------------------------------------------------------------------

  static LeafDiagnosis _heuristic(img.Image source) {
    // A small copy keeps the scan fast even on low-end phones.
    final image = img.copyResize(source, width: 96);
    final counts = <String, int>{};
    int total = 0;
    double brightnessSum = 0;

    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final p = image.getPixel(x, y);
        final r = p.r.toInt();
        final g = p.g.toInt();
        final b = p.b.toInt();
        brightnessSum += (r + g + b) / 3;
        final bucket = _classify(r, g, b);
        counts[bucket] = (counts[bucket] ?? 0) + 1;
        total++;
      }
    }

    if (total == 0) {
      return const LeafDiagnosis(
        key: 'unknown',
        confidence: 0,
        severity: 'none',
      );
    }

    double ratio(String k) => (counts[k] ?? 0) / total;

    final green = ratio('green');
    final white = ratio('white');
    final yellow = ratio('yellow');
    final orange = ratio('orange');
    final brown = ratio('brown');
    final dark = ratio('dark');
    final avgBrightness = brightnessSum / total;

    final red = ratio('red');
    final pestHole = ratio('dark') + ratio('other');

    // A very dark or very flat photo cannot be judged reliably.
    if (avgBrightness < 35) {
      return const LeafDiagnosis(
        key: 'unknown',
        confidence: 0.2,
        severity: 'none',
      );
    }

    String key;
    double strength;

    if (green >= 0.60 &&
        white < 0.15 &&
        yellow < 0.15 &&
        brown + orange + dark < 0.18) {
      key = 'healthy';
      strength = green;
    } else if (white >= 0.20 && white >= yellow && white >= brown) {
      key = 'mildew';
      strength = white;
    } else if (yellow >= 0.20 && yellow >= white && yellow >= orange) {
      key = 'deficiency';
      strength = yellow;
    } else if (orange >= 0.12 && orange >= brown) {
      key = 'rust';
      strength = orange;
    } else if (brown >= 0.30 || (brown + dark) >= 0.40) {
      key = 'blight';
      strength = brown + dark;
    } else if (brown >= 0.10 || dark >= 0.10) {
      key = 'leaf_spot';
      strength = brown + dark;
    } else if (red >= 0.20 && pestHole >= 0.20) {
      key = 'pest';
      strength = red;
    } else if (green < 0.35) {
      key = 'leaf_spot';
      strength = 1 - green;
    } else {
      key = 'healthy';
      strength = green;
    }

    final affected = (1 - green).clamp(0.0, 1.0);
    final severity = _severity(key, affected);
    final confidence = (0.55 + strength * 0.8).clamp(0.5, 0.96).toDouble();

    return LeafDiagnosis(
      key: key,
      confidence: double.parse(confidence.toStringAsFixed(2)),
      severity: severity,
    );
  }

  /// Maps a pixel to a colour bucket. Order matters: dark and desaturated
  /// pixels are recognised before the hue families.
  static String _classify(int r, int g, int b) {
    final maxV = math.max(r, math.max(g, b));
    final minV = math.min(r, math.min(g, b));
    final value = maxV / 255.0;
    final sat = maxV == 0 ? 0.0 : (maxV - minV) / maxV;

    if (value < 0.18) return 'dark';
    if (sat < 0.16 && value > 0.60) return 'white';
    if (g > r * 1.08 && g > b * 1.08 && g > 50) return 'green';
    if (r > 150 && g > 130 && b < 110 && r >= g - 10) return 'yellow';
    if (r > 110 && g >= 55 && g <= 165 && b < 110 && r > g && g > b) {
      return 'orange';
    }
    if (r >= 60 && g < 120 && b < 100 && r > g && r > b) return 'brown';
    if (sat < 0.20) return 'white';
    if (r > g && r > b) return 'red';
    return 'other';
  }

  static String _severity(String key, double affected) {
    if (key == 'healthy') return 'none';
    if (affected < 0.18) return 'low';
    if (affected < 0.38) return 'moderate';
    return 'high';
  }

  static Future<Uint8List?> _readBytes(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      return await file.readAsBytes();
    } catch (_) {
      return null;
    }
  }
}
