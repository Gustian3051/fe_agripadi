import 'env.dart';

const String kGroqApiKey = kGroqApiKeyEnv;
const String kGroqModel = 'qwen/qwen3.8-27b';
const String kGroqBaseUrl =
    'https://api.groq.com/openai/v1/chat/completions';

const double kCalibrationTemperature = 0.47862815512869405;
const double kConfidenceThreshold = 0.39665791392326355;

const List<String> kVariants = ['fp8', 'fp16', 'fp32', 'int8', 'int16', 'int32'];

const Map<String, String> kVariantLabels = {
  'fp8': 'FP8',
  'fp16': 'FP16',
  'fp32': 'FP32',
  'int8': 'INT8',
  'int16': 'INT16',
  'int32': 'INT32',
};

const Map<String, String> kModelPaths = {
  'fp8': 'assets/models/mobilenet_v3_small_fp8.onnx',
  'fp16': 'assets/models/mobilenet_v3_small_fp16.onnx',
  'fp32': 'assets/models/mobilenet_v3_small_fp32.onnx',
  'int8': 'assets/models/mobilenet_v3_small_int8.onnx',
  'int16': 'assets/models/mobilenet_v3_small_int16.onnx',
  'int32': 'assets/models/mobilenet_v3_small_int32.onnx',
};

const Map<String, String> kLabelDisplayNames = {
  'penggerek_batang': 'Penggerek Batang',
  'wereng_batang_cokelat': 'Wereng Batang Cokelat',
  'walang_sangit': 'Walang Sangit',
  'bukan_hama': 'Bukan Hama',
};

// Maps model label key → CSV target_pest value
const Map<String, String> kLabelToPestTarget = {
  'penggerek_batang': 'penggerek batang',
  'wereng_batang_cokelat': 'wereng batang cokelat',
  'walang_sangit': 'walang sangit',
};

// Order matches labels.json
const List<String> kLabelsOrder = [
  'penggerek_batang',
  'wereng_batang_cokelat',
  'walang_sangit',
  'bukan_hama',
];
