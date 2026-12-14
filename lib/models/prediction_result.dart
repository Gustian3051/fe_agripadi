import 'pesticide_model.dart';

class ClassificationResult {
  final String label;
  final String displayName;
  final double confidence;
  final String variant;
  final bool isAboveThreshold;
  final List<Pesticide> pesticides;
  String? llmNarrative;
  bool isLlmLoading;
  String? llmError;

  ClassificationResult({
    required this.label,
    required this.displayName,
    required this.confidence,
    required this.variant,
    required this.isAboveThreshold,
    required this.pesticides,
    this.llmNarrative,
    this.isLlmLoading = false,
    this.llmError,
  });

  bool get isPest => label != 'bukan_hama';
}
