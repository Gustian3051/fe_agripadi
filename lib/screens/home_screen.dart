import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../constants.dart';
import '../models/pesticide_model.dart';
import '../models/prediction_result.dart';
import '../services/classifier_service.dart';
import '../services/llm_service.dart';
import '../services/pesticide_service.dart';
import 'result_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _picker = ImagePicker();
  final _classifier = ClassifierService();
  final _llmService = LlmService();

  Uint8List? _imageBytes;
  String _selectedVariant = 'fp32';
  bool _isAnalyzing = false;
  String _statusMessage = '';

  Future<void> _pickImage(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 1024,
      maxHeight: 1024,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() => _imageBytes = bytes);
  }

  Future<void> _analyze() async {
    if (_imageBytes == null) return;

    setState(() {
      _isAnalyzing = true;
      _statusMessage = 'Memuat model ${kVariantLabels[_selectedVariant]}...';
    });

    late ClassificationResult result;

    try {
      setState(() => _statusMessage = 'Mengklasifikasi gambar...');

      final inference =
          await _classifier.classify(_imageBytes!, _selectedVariant);

      final label = inference['label'] as String;
      final confidence = inference['confidence'] as double;
      final displayName = kLabelDisplayNames[label] ?? label;
      final isAbove = confidence >= kConfidenceThreshold;

      setState(() => _statusMessage = 'Memuat data pestisida...');

      List<Pesticide> pesticides = [];
      if (label != 'bukan_hama') {
        pesticides = await PesticideService.getByLabel(label);
      }

      result = ClassificationResult(
        label: label,
        displayName: displayName,
        confidence: confidence,
        variant: _selectedVariant,
        isAboveThreshold: isAbove,
        pesticides: pesticides,
        isLlmLoading: true,
      );

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            imageBytes: _imageBytes!,
            result: result,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString().replaceFirst('Exception: ', '')}'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
      return;
    } finally {
      // Reset home screen loading state right after navigation/error —
      // before the LLM call, so back-navigation sees a clean state.
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
          _statusMessage = '';
        });
      }
    }

    // Fire-and-forget LLM narrative fetch, runs after home screen is reset.
    unawaited(_fetchLlmNarrative(result));
  }

  Future<void> _fetchLlmNarrative(ClassificationResult result) async {
    try {
      final narrative = await _llmService.generateNarrative(
        label: result.label,
        displayName: result.displayName,
        confidence: result.confidence,
        variant: result.variant,
        isAboveThreshold: result.isAboveThreshold,
        pesticides: result.pesticides,
      );
      result.llmNarrative = narrative;
      result.isLlmLoading = false;
    } catch (e) {
      result.llmError =
          e.toString().replaceFirst('Exception: ', '');
      result.isLlmLoading = false;
    }
  }

  @override
  void dispose() {
    unawaited(_classifier.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        title: const Text(
          'AgriPadi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(cs),
            const SizedBox(height: 24),
            _buildImagePicker(cs),
            const SizedBox(height: 24),
            _buildVariantSelector(cs),
            const SizedBox(height: 32),
            _buildAnalyzeButton(cs),
            if (_isAnalyzing && _statusMessage.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildStatusRow(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ColorScheme cs) {
    return Column(
      children: [
        Icon(Icons.eco, size: 48, color: cs.primary),
        const SizedBox(height: 8),
        Text(
          'Deteksi Hama Padi',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Ambil atau unggah foto tanaman padi\nuntuk mendeteksi jenis hama',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: cs.onSurface.withAlpha(160),
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildImagePicker(ColorScheme cs) {
    return Container(
      height: 260,
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: cs.outline.withAlpha(80),
          width: 1.5,
        ),
      ),
      child: _imageBytes != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(
                _imageBytes!,
                fit: BoxFit.cover,
                width: double.infinity,
              ),
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_photo_alternate_outlined,
                  size: 64,
                  color: cs.onSurfaceVariant.withAlpha(120),
                ),
                const SizedBox(height: 12),
                Text(
                  'Belum ada gambar dipilih',
                  style: TextStyle(
                    color: cs.onSurfaceVariant,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildVariantSelector(ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pilih Varian Model',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kVariants.map((v) {
            final selected = v == _selectedVariant;
            return GestureDetector(
              onTap: _isAnalyzing ? null : () => setState(() => _selectedVariant = v),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? cs.primary : cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected ? cs.primary : cs.outline.withAlpha(80),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  kVariantLabels[v]!,
                  style: TextStyle(
                    color: selected ? cs.onPrimary : cs.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        Text(
          'Varian terpilih: ${kVariantLabels[_selectedVariant]} — '
          'mobilenet_v3_small_$_selectedVariant.onnx',
          style: TextStyle(
            fontSize: 12,
            color: cs.onSurface.withAlpha(120),
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  Widget _buildAnalyzeButton(ColorScheme cs) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    _isAnalyzing ? null : () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Kamera'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isAnalyzing
                    ? null
                    : () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Galeri'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed:
                (_imageBytes != null && !_isAnalyzing) ? _analyze : null,
            icon: _isAnalyzing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.search),
            label: Text(
              _isAnalyzing ? 'Menganalisis...' : 'Analisis Hama',
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold),
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 10),
        Text(_statusMessage, style: const TextStyle(fontSize: 13)),
      ],
    );
  }
}
