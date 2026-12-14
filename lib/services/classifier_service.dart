import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:image/image.dart' as img;

import '../constants.dart';

class ClassifierService {
  final _ort = OnnxRuntime();
  OrtSession? _session;
  String? _currentVariant;

  Future<void> _ensureSession(String variant) async {
    if (_currentVariant == variant && _session != null) return;

    await _session?.close();
    _session = null;

    final modelPath = kModelPaths[variant]!;
    _session = await _ort.createSessionFromAsset(modelPath);
    _currentVariant = variant;
  }

  Future<Map<String, dynamic>> classify(
      Uint8List imageBytes, String variant) async {
    await _ensureSession(variant);
    final session = _session!;

    final inputData = _preprocessImage(imageBytes);

    final inputName = session.inputNames.isNotEmpty
        ? session.inputNames.first
        : 'input';
    final outputName = session.outputNames.isNotEmpty
        ? session.outputNames.first
        : 'output';

    final inputTensor = await OrtValue.fromList(inputData, [1, 3, 224, 224]);

    final outputs = await session.run({inputName: inputTensor});

    final outValue = outputs[outputName]!;
    final flatData = await outValue.asFlattenedList();
    final rawScores =
        flatData.map((v) => (v as num).toDouble()).toList();

    await inputTensor.dispose();
    await outValue.dispose();

    final calibrated = _calibrate(rawScores);

    int maxIdx = 0;
    for (int i = 1; i < calibrated.length; i++) {
      if (calibrated[i] > calibrated[maxIdx]) maxIdx = i;
    }

    final label = kLabelsOrder[maxIdx];
    final confidence = calibrated[maxIdx];

    return {
      'label': label,
      'confidence': confidence,
      'scores': Map.fromIterables(kLabelsOrder, calibrated),
    };
  }

  Float32List _preprocessImage(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) throw Exception('Gagal mendekode gambar');

    // Center-crop to square
    final side = math.min(decoded.width, decoded.height);
    final cx = (decoded.width - side) ~/ 2;
    final cy = (decoded.height - side) ~/ 2;
    final cropped =
        img.copyCrop(decoded, x: cx, y: cy, width: side, height: side);

    // Resize to 224x224
    final resized = img.copyResize(cropped, width: 224, height: 224);

    // CHW float32 layout: [1, 3, 224, 224], pixel values 0–255
    // (normalization is baked into the exported graph)
    final tensor = Float32List(3 * 224 * 224);
    for (int y = 0; y < 224; y++) {
      for (int x = 0; x < 224; x++) {
        final pixel = resized.getPixel(x, y);
        final base = y * 224 + x;
        tensor[0 * 224 * 224 + base] = pixel.r.toDouble();
        tensor[1 * 224 * 224 + base] = pixel.g.toDouble();
        tensor[2 * 224 * 224 + base] = pixel.b.toDouble();
      }
    }
    return tensor;
  }

  List<double> _calibrate(List<double> raw) {
    // If outputs look like probabilities (all ≥ 0, sum ≈ 1), convert to logits
    final sum = raw.fold<double>(0, (a, b) => a + b);
    final allNonNeg = raw.every((v) => v >= -1e-4);
    final logits = (allNonNeg && (sum - 1.0).abs() < 0.1)
        ? raw.map((p) => math.log(p.clamp(1e-10, 1.0))).toList()
        : raw;

    // Apply temperature scaling, then softmax
    final scaled =
        logits.map((l) => l / kCalibrationTemperature).toList();
    final maxVal = scaled.reduce(math.max);
    final expVals = scaled.map((s) => math.exp(s - maxVal)).toList();
    final expSum = expVals.fold<double>(0, (a, b) => a + b);
    return expVals.map((e) => e / expSum).toList();
  }

  Future<void> dispose() async {
    await _session?.close();
    _session = null;
    _currentVariant = null;
  }
}
