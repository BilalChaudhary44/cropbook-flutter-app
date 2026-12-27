import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'leaf_analyzer.dart';

/// On-device PlantVillage disease classifier for the AI Leaf Scan module.
///
/// The bundled model (`assets/models/plant_disease_model.tflite`) takes a
/// 224×224 RGB image normalised to [-1, 1] and returns a 38-class softmax. The
/// class names live in `assets/models/plant_labels.txt` (one per line) and are
/// loaded at runtime, so the model/labels pair can be swapped without code
/// changes. When the files are missing or the native runtime is unavailable the
/// analyser falls back to its offline colour engine.
class TfliteLeafModel implements LeafModelRunner {
  static const String modelPath = 'assets/models/plant_disease_model.tflite';
  static const String labelsPath = 'assets/models/plant_labels.txt';

  /// Below this softmax score the prediction is treated as "not sure" and the
  /// result is reported as unreadable instead of a (probably wrong) disease.
  static const double minConfidence = 0.50;

  final Interpreter _interpreter;
  final List<String> _labels;

  TfliteLeafModel._(this._interpreter, this._labels);

  static TfliteLeafModel? _cached;
  static bool _tried = false;

  static Future<TfliteLeafModel?> load() async {
    if (_cached != null) return _cached;
    if (_tried) return null;
    _tried = true;
    try {
      final labels = await _loadLabels();
      final interpreter = await Interpreter.fromAsset(modelPath);
      _cached = TfliteLeafModel._(interpreter, labels);
      return _cached;
    } catch (_) {
      return null;
    }
  }

  /// Installs the model on [LeafAnalyzer.model] when one is bundled.
  static Future<void> enable() async {
    final model = await load();
    if (model != null) LeafAnalyzer.model = model;
  }

  static Future<List<String>> _loadLabels() async {
    final raw = await rootBundle.loadString(labelsPath);
    return raw
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
  }

  @override
  Future<LeafDiagnosis?> classify(img.Image image) async {
    try {
      final inShape = _interpreter.getInputTensor(0).shape;
      final height = inShape[1];
      final width = inShape[2];
      final resized = img.copyResize(image, width: width, height: height);

      // MobileNet-style preprocessing: scale to [-1, 1].
      final input = List.generate(
        1,
        (_) => List.generate(
          height,
          (y) => List.generate(
            width,
            (x) {
              final p = resized.getPixel(x, y);
              return [
                p.r / 127.5 - 1.0,
                p.g / 127.5 - 1.0,
                p.b / 127.5 - 1.0,
              ];
            },
          ),
        ),
      );

      final outShape = _interpreter.getOutputTensor(0).shape;
      final classes = outShape.last;
      final output = List.generate(1, (_) => List.filled(classes, 0.0));

      _interpreter.run(input, output);

      final scores =
          (output[0] as List).map((e) => (e as num).toDouble()).toList();
      var best = 0;
      var bestScore = scores.isEmpty ? 0.0 : scores[0];
      for (var i = 1; i < scores.length; i++) {
        if (scores[i] > bestScore) {
          best = i;
          bestScore = scores[i];
        }
      }

      final label = best < _labels.length ? _labels[best] : 'unknown';
      final confidence = bestScore.clamp(0.0, 1.0).toDouble();

      // A low score means the model is guessing; report it as unreadable
      // rather than showing a confident-looking wrong disease.
      if (confidence < minConfidence) {
        return LeafDiagnosis(
          key: 'unknown',
          confidence: confidence,
          severity: 'none',
          fromModel: true,
          label: label,
        );
      }

      final key = mapKey(label);
      return LeafDiagnosis(
        key: key,
        confidence: confidence,
        severity: severityFor(key),
        fromModel: true,
        label: label,
      );
    } catch (_) {
      return null;
    }
  }

  /// Maps a PlantVillage class name to one of the app's advice categories.
  static String mapKey(String label) {
    final l = label.toLowerCase();
    if (l.contains('healthy')) return 'healthy';
    if (l.contains('rust')) return 'rust';
    if (l.contains('mildew') || l.contains('mold') || l.contains('mould')) {
      return 'mildew';
    }
    if (l.contains('mite')) return 'pest';
    if (l.contains('blight') || l.contains('scorch')) return 'blight';
    if (l.contains('greening') || l.contains('yellow') || l.contains('curl')) {
      return 'deficiency';
    }
    // leaf spot, scab, black rot, measles, bacterial/target spot, mosaic virus.
    return 'leaf_spot';
  }

  /// Estimated severity for a mapped [key] (the model only predicts the class,
  /// not how advanced the infection is).
  static String severityFor(String key) {
    switch (key) {
      case 'healthy':
        return 'none';
      case 'blight':
        return 'high';
      case 'rust':
      case 'mildew':
      case 'deficiency':
        return 'moderate';
      default:
        return 'low';
    }
  }
}
