import 'dart:convert';
import 'package:http/http.dart' as http;

import '../constants.dart';
import '../models/pesticide_model.dart';

class LlmService {
  static const String _systemPrompt =
      'Kamu adalah ahli pertanian dan entomologi padi yang berpengalaman di Indonesia, '
      'dengan keahlian dalam Pengendalian Hama Terpadu (PHT) dan penggunaan pestisida. '
      'Jawab selalu dalam Bahasa Indonesia yang lugas, mudah dipahami petani awam, '
      'informatif, dan langsung actionable. Hindari jargon ilmiah yang tidak perlu. '
      'Format jawaban dengan markdown yang rapi menggunakan heading (##) dan bullet points.';

  Future<String> generateNarrative({
    required String label,
    required String displayName,
    required double confidence,
    required String variant,
    required bool isAboveThreshold,
    required List<Pesticide> pesticides,
  }) async {
    final userMessage = _buildPrompt(
      label: label,
      displayName: displayName,
      confidence: confidence,
      variant: variant,
      isAboveThreshold: isAboveThreshold,
      pesticides: pesticides,
    );

    final response = await http
        .post(
          Uri.parse(kGroqBaseUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $kGroqApiKey',
          },
          body: jsonEncode({
            'model': kGroqModel,
            'messages': [
              {'role': 'system', 'content': _systemPrompt},
              {'role': 'user', 'content': userMessage},
            ],
            'max_tokens': 3000,
            'temperature': 0.6,
          }),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode != 200) {
      final preview = response.body.length > 300
          ? '${response.body.substring(0, 300)}...'
          : response.body;
      throw Exception('HTTP ${response.statusCode}: $preview');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Format respons LLM tidak valid');
    }

    final choices = decoded['choices'] as List?;
    if (choices == null || choices.isEmpty) {
      throw Exception('Respons LLM tidak mengandung choices');
    }

    final raw =
        (choices[0] as Map<String, dynamic>)['message']?['content'] as String?;
    if (raw == null || raw.trim().isEmpty) {
      throw Exception('Konten narasi dari LLM kosong');
    }

    // Qwen3 menghasilkan blok <think>...</think> sebelum jawaban.
    // Strip agar tidak tampil di UI.
    return _stripThinkingTokens(raw);
  }

  /// Menghapus blok internal reasoning Qwen3: `<think>...</think>`
  String _stripThinkingTokens(String raw) {
    final cleaned = raw
        .replaceAll(RegExp(r'<think>.*?</think>', dotAll: true), '')
        .trim();
    return cleaned.isEmpty ? raw.trim() : cleaned;
  }

  String _buildPrompt({
    required String label,
    required String displayName,
    required double confidence,
    required String variant,
    required bool isAboveThreshold,
    required List<Pesticide> pesticides,
  }) {
    final pct = (confidence * 100).toStringAsFixed(1);
    final thresholdPct = (kConfidenceThreshold * 100).toStringAsFixed(1);
    final confidenceNote = isAboveThreshold
        ? 'di atas threshold ($thresholdPct%) — deteksi dianggap valid'
        : 'di bawah threshold ($thresholdPct%) — perlu verifikasi visual';

    if (label == 'bukan_hama') {
      return '''Hasil deteksi model AI MobileNet V3 Small (varian **$variant**):
- Hasil: **Bukan Hama**
- Confidence: **$pct%** ($confidenceNote)

Berikan analisis singkat yang berguna untuk petani, mencakup:

## 1. Interpretasi Hasil
Apa artinya ketika AI tidak mendeteksi hama pada gambar ini dengan confidence $pct%?

## 2. Kapan Perlu Waspada
Kondisi apa yang harus membuat petani tetap melakukan pengecekan manual meski AI tidak mendeteksi hama?

## 3. Tips Pemantauan Rutin
Panduan pemantauan hama padi yang baik untuk petani.

/no_think''';
    }

    final pesticideSummary = _buildPesticideSummary(pesticides);

    return '''Hasil deteksi model AI MobileNet V3 Small (varian **$variant**):
- Hama terdeteksi: **$displayName**
- Confidence: **$pct%** ($confidenceNote)

Pestisida yang direkomendasikan berdasarkan registrasi Kementan RI:
$pesticideSummary

Berikan analisis komprehensif untuk petani, mencakup:

## 1. Mengenal $displayName
Ciri khas, cara menyerang tanaman padi, dan dampak kerugian yang ditimbulkan.

## 2. Interpretasi Hasil AI
Apa arti confidence $pct% dalam konteks deteksi lapangan? Seberapa andal hasil ini?

## 3. Cara Penggunaan Pestisida
Panduan praktis penggunaan pestisida di atas secara aman dan efektif (dosis, waktu, cara aplikasi).

## 4. Pengendalian Hama Terpadu (PHT)
Kombinasi pengendalian fisik, biologis, dan kimiawi yang direkomendasikan.

## 5. Waktu Terbaik Bertindak
Kapan petani harus segera mengaplikasikan pengendalian berdasarkan kondisi serangan.

/no_think''';
  }

  String _buildPesticideSummary(List<Pesticide> pesticides) {
    if (pesticides.isEmpty) return '(Tidak ada data pestisida tersedia)';

    final Map<String, List<Pesticide>> grouped = {};
    for (final p in pesticides) {
      grouped.putIfAbsent(p.productName, () => []).add(p);
    }

    return grouped.entries.take(10).map((entry) {
      final first = entry.value.first;
      final ingredients = entry.value
          .map((p) =>
              '${p.ingredientName} ${p.ingredientConcentration} ${p.ingredientUnit}')
          .join(', ');
      return '- **${entry.key}** (${first.formulation}): $ingredients'
          ' | Dosis: ${first.doseValue} ${first.doseUnit}';
    }).join('\n');
  }
}
