import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../constants.dart';
import '../models/pesticide_model.dart';
import '../models/prediction_result.dart';

class ResultScreen extends StatefulWidget {
  final Uint8List imageBytes;
  final ClassificationResult result;

  const ResultScreen({
    super.key,
    required this.imageBytes,
    required this.result,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _showAllPesticides = false;

  @override
  void initState() {
    super.initState();
    _waitForLlm();
  }

  Future<void> _waitForLlm() async {
    // Poll until LLM completes or screen is disposed.
    while (mounted && widget.result.isLlmLoading) {
      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted) setState(() {});
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final result = widget.result;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        title: const Text(
          'Hasil Analisis',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildImageCard(cs),
            const SizedBox(height: 16),
            _buildClassificationCard(cs, result),
            if (result.isPest && result.pesticides.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildPesticideCard(cs, result.pesticides),
            ],
            const SizedBox(height: 16),
            _buildLlmCard(cs, result),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildImageCard(ColorScheme cs) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.memory(
          widget.imageBytes,
          height: 220,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  Widget _buildClassificationCard(
      ColorScheme cs, ClassificationResult result) {
    final pct = (result.confidence * 100).toStringAsFixed(1);
    final isAbove = result.isAboveThreshold;
    final confidenceColor = result.isPest
        ? (isAbove ? Colors.green.shade700 : Colors.orange.shade700)
        : Colors.blue.shade700;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bug_report_outlined, color: cs.primary, size: 22),
                const SizedBox(width: 8),
                Text(
                  'Hasil Klasifikasi',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: cs.onSurface,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            _infoRow('Nama Hama', result.displayName, cs,
                valueStyle: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 10),
            _infoRow(
              'Confidence',
              '$pct%',
              cs,
              valueStyle: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: confidenceColor,
              ),
            ),
            const SizedBox(height: 6),
            _buildConfidenceBar(result.confidence, confidenceColor),
            const SizedBox(height: 10),
            _infoRow(
              'Varian Model',
              '${kVariantLabels[result.variant]} — mobilenet_v3_small_${result.variant}.onnx',
              cs,
            ),
            const SizedBox(height: 8),
            if (!isAbove)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        size: 18, color: Colors.orange.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Confidence di bawah threshold (${(kConfidenceThreshold * 100).toStringAsFixed(1)}%). '
                        'Disarankan verifikasi manual.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfidenceBar(double confidence, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: confidence.clamp(0.0, 1.0),
            minHeight: 8,
            backgroundColor: color.withAlpha(40),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('0%',
                style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
            Text(
              'Threshold: ${(kConfidenceThreshold * 100).toStringAsFixed(1)}%',
              style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
            ),
            Text('100%',
                style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
          ],
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value, ColorScheme cs,
      {TextStyle? valueStyle}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: cs.onSurface.withAlpha(160),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: valueStyle ??
                TextStyle(fontSize: 13, color: cs.onSurface),
          ),
        ),
      ],
    );
  }

  Widget _buildPesticideCard(ColorScheme cs, List<Pesticide> pesticides) {
    final Map<String, List<Pesticide>> grouped = {};
    for (final p in pesticides) {
      grouped.putIfAbsent(p.productName, () => []).add(p);
    }

    const int previewCount = 10;
    final entries = grouped.entries.toList();
    final hasMore = entries.length > previewCount;
    final visible = _showAllPesticides ? entries : entries.take(previewCount).toList();

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.science_outlined, color: cs.primary, size: 22),
                const SizedBox(width: 8),
                Text(
                  'Rekomendasi Pestisida',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: cs.onSurface,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 12),
              child: Text(
                '${grouped.length} produk terdaftar (${pesticides.length} bahan aktif)'
                '${!_showAllPesticides && hasMore ? ' — menampilkan $previewCount' : ''}',
                style: TextStyle(
                  fontSize: 12,
                  color: cs.onSurface.withAlpha(140),
                ),
              ),
            ),
            ...visible.map((entry) =>
                _buildPesticideItem(cs, entry.key, entry.value)),
            if (hasMore)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _showAllPesticides = !_showAllPesticides),
                    icon: Icon(
                      _showAllPesticides
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: 18,
                    ),
                    label: Text(
                      _showAllPesticides
                          ? 'Sembunyikan'
                          : 'Lihat Semua (${entries.length} produk)',
                      style: const TextStyle(fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: cs.primary,
                      side: BorderSide(color: cs.primary.withAlpha(80)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPesticideItem(
      ColorScheme cs, String productName, List<Pesticide> items) {
    final first = items.first;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withAlpha(60),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cs.primary.withAlpha(40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  productName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: cs.primary.withAlpha(30),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  first.formulation,
                  style: TextStyle(
                    fontSize: 11,
                    color: cs.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...items.map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '• ${p.ingredientName} ${p.ingredientConcentration} ${p.ingredientUnit}',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurface.withAlpha(180),
                  ),
                ),
              )),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.straighten, size: 13, color: cs.secondary),
              const SizedBox(width: 4),
              Text(
                'Dosis: ${first.doseValue} ${first.doseUnit}',
                style: TextStyle(
                  fontSize: 12,
                  color: cs.secondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Text(
                'Reg: ${first.registeredAt.split('T').first}',
                style: TextStyle(
                  fontSize: 10,
                  color: cs.onSurface.withAlpha(100),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLlmCard(ColorScheme cs, ClassificationResult result) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome_outlined, color: cs.primary, size: 22),
                const SizedBox(width: 8),
                Text(
                  'Analisis AI',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: cs.onSurface,
                  ),
                ),
                const Spacer(),
                Text(
                  kGroqModel,
                  style: TextStyle(
                    fontSize: 11,
                    color: cs.onSurface.withAlpha(100),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            if (result.isLlmLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('Menghasilkan analisis AI...',
                          style: TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              )
            else if (result.llmError != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline,
                          color: Colors.red.shade700, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          result.llmError!,
                          style: TextStyle(
                            color: Colors.red.shade800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (result.llmNarrative != null)
              MarkdownBody(
                data: result.llmNarrative!,
                styleSheet: MarkdownStyleSheet(
                  p: TextStyle(fontSize: 14, color: cs.onSurface, height: 1.6),
                  h1: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: cs.onSurface),
                  h2: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: cs.onSurface),
                  h3: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: cs.primary),
                  strong: const TextStyle(fontWeight: FontWeight.bold),
                  listBullet: TextStyle(
                      fontSize: 14, color: cs.onSurface),
                ),
              )
            else
              const Text('Narasi belum tersedia.'),
          ],
        ),
      ),
    );
  }
}
