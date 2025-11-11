import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

class TFLiteService {
  static final TFLiteService _instance = TFLiteService._internal();
  factory TFLiteService() => _instance;
  TFLiteService._internal();

  late Interpreter _interpreter;
  late List<String> _labels;
  bool _loaded = false;

  Future<void> loadModel() async {
    if (_loaded) return;
    // Load the TFLite model from assets (path declared in pubspec.yaml)
    try {
      debugPrint('TFLiteService: Loading model from assets...');
      _interpreter = await Interpreter.fromAsset('assets/model/MobileNetV2_model.tflite');
      // Load labels using rootBundle (assets packaged inside app)
      final labelData = await rootBundle.loadString('assets/model/labels.txt');
      _labels = labelData.split('\n').where((e) => e.isNotEmpty).toList();
      _loaded = true;
      debugPrint('TFLiteService: Model loaded successfully. Labels: ${_labels.length}');
    } catch (e, st) {
      debugPrint('TFLiteService: Error loading model: $e');
      debugPrint(st.toString());
      rethrow;
    }
  }

  Future<Map<String, dynamic>> predict(File imageFile) async {
    if (!_loaded) await loadModel();
    try {
      debugPrint('TFLiteService: Predict start for ${imageFile.path}');
      final bytes = await imageFile.readAsBytes();
      final image = img.decodeImage(bytes)!;
      final resized = img.copyResize(image, width: 224, height: 224);

      // Create input tensor with shape [1,224,224,3]
      final input = List.generate(1, (_) => List.generate(224, (_) => List.generate(224, (_) => List.filled(3, 0.0))));
      debugPrint('TFLiteService: Input shape=[1,224,224,3]');
      debugPrint('TFLiteService: Output shape=[1,${_labels.length}]');

      // Log a few sample pixel values (raw and normalized) to help debugging
      final List<List<int>> sampleCoords = [
        [0, 0],
        [112, 112],
        [223, 223],
      ];
      for (final c in sampleCoords) {
        final sx = c[0];
        final sy = c[1];
        if (sx < resized.width && sy < resized.height) {
          final sp = resized.getPixel(sx, sy);
          final sr = sp.r;
          final sg = sp.g;
          final sb = sp.b;
          final nr = (sr / 127.5) - 1.0;
          final ng = (sg / 127.5) - 1.0;
          final nb = (sb / 127.5) - 1.0;
          debugPrint('TFLiteService: Sample pixel ($sx,$sy) raw=($sr,$sg,$sb) norm=(${nr.toStringAsFixed(3)},${ng.toStringAsFixed(3)},${nb.toStringAsFixed(3)})');
        }
      }
      for (int y = 0; y < 224; y++) {
        for (int x = 0; x < 224; x++) {
          final pixel = resized.getPixel(x, y);
          final r = pixel.r;
          final g = pixel.g;
          final b = pixel.b;
          // normalize to [-1,1]
          input[0][y][x][0] = (r / 127.5) - 1.0;
          input[0][y][x][1] = (g / 127.5) - 1.0;
          input[0][y][x][2] = (b / 127.5) - 1.0;
        }
      }

      debugPrint('TFLiteService: Preprocessing done, running interpreter...');
      // Prepare output buffer: many models output [1,num_classes]
      final output = List.generate(1, (_) => List.filled(_labels.length, 0.0));
      _interpreter.run(input, output);
      debugPrint('TFLiteService: Interpreter run completed');
      final confidences = (output[0] as List).cast<double>();
      double maxVal = confidences[0];
      int maxIdx = 0;
      for (int i = 1; i < confidences.length; i++) {
        if (confidences[i] > maxVal) {
          maxVal = confidences[i];
          maxIdx = i;
        }
      }
      // Log top-K confidences (K=10 or labels length if smaller)
      final k = confidences.length < 10 ? confidences.length : 10;
      final topStr = List.generate(k, (i) => '$i:${confidences[i].toStringAsFixed(4)}').join(', ');
      debugPrint('TFLiteService: Top $k confidences: $topStr');
      debugPrint('TFLiteService: Prediction result label=${_labels[maxIdx]} confidence=${confidences[maxIdx]}');
      return {'label': _labels[maxIdx], 'confidence': confidences[maxIdx]};
    } catch (e, st) {
      debugPrint('TFLiteService: Predict error: $e');
      debugPrint(st.toString());
      rethrow;
    }
  }
}
