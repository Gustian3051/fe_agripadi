# AgriPadi — Aplikasi Klasifikasi Hama Padi

Aplikasi mobile Flutter untuk penelitian deteksi dan klasifikasi hama padi menggunakan model **MobileNet V3 Small** (ONNX) dengan dukungan analisis naratif berbasis **LLM (Qwen 3.8B via Groq API)**.

---

## Fitur Utama

- **Klasifikasi Hama** — deteksi hama dari foto menggunakan 6 varian model ONNX (FP8, FP16, FP32, INT8, INT16, INT32)
- **Pemilihan Varian Model** — pengguna memilih presisi model untuk perbandingan performa
- **Confidence Calibration** — temperature scaling dengan threshold adaptif hasil kalibrasi
- **Rekomendasi Pestisida** — data pestisida terdaftar Kementan RI dari CSV, difilter per jenis hama
- **Analisis AI** — narasi komprehensif dari LLM (Qwen 3.8B-27B via Groq) mencakup identifikasi hama, interpretasi hasil, panduan pengendalian PHT
- **Render Markdown** — output LLM ditampilkan dengan format heading dan bullet yang rapi

---

## Kelas Klasifikasi

| Label | Nama Tampilan |
|---|---|
| `penggerek_batang` | Penggerek Batang |
| `wereng_batang_cokelat` | Wereng Batang Cokelat |
| `walang_sangit` | Walang Sangit |
| `bukan_hama` | Bukan Hama |

---

## Arsitektur

```
lib/
├── main.dart                    # Entry point, MaterialApp + tema hijau
├── constants.dart               # API key, model paths, label maps, threshold
├── models/
│   ├── prediction_result.dart   # ClassificationResult (label, confidence, pesticides, LLM)
│   └── pesticide_model.dart     # Pesticide data class + fromCsvRow()
├── services/
│   ├── classifier_service.dart  # ONNX inference (flutter_onnxruntime)
│   ├── pesticide_service.dart   # Loader CSV pestisida + filter per hama
│   └── llm_service.dart         # Groq API + strip Qwen3 thinking tokens
└── screens/
    ├── home_screen.dart         # Kamera/galeri, pemilihan varian, trigger inference
    └── result_screen.dart       # Tampilan hasil: klasifikasi, pestisida, narasi LLM
```

### Alur Utama

```
Foto (kamera/galeri)
  → Pilih varian model (FP8–INT32)
  → ClassifierService: preprocess → ONNX inference → temperature calibration
  → PesticideService: filter CSV berdasarkan label hama
  → ResultScreen tampil (navigasi segera)
  → LlmService: generate narasi async (fire-and-forget) → polling selesai
```

---

## Model & Kalibrasi

| Parameter | Nilai |
|---|---|
| Arsitektur | MobileNet V3 Small |
| Input | `[1, 3, 224, 224]` — CHW, float32, range 0–255 |
| Normalisasi | Sudah di-bake dalam graph |
| Temperature | `0.47862815512869405` |
| Threshold | `0.39665791392326355` (~39.7%) |
| Varian | FP8, FP16, FP32, INT8, INT16, INT32 |

Kalibrasi menggunakan **temperature scaling**: `softmax(logits / T)`. Jika output model sudah berupa probabilitas (sum ≈ 1), dikonversi ke log-space terlebih dahulu sebelum dibagi temperature.

---

## LLM — Groq + Qwen 3

| Parameter | Nilai |
|---|---|
| Provider | Groq API |
| Model | `qwen/qwen3.8-27b` |
| `max_tokens` | 3000 |
| `temperature` | 0.6 |
| Bahasa | Indonesia |

**Thinking tokens**: Qwen3 menghasilkan blok `<think>...</think>` sebelum jawaban. Di-strip via regex sebelum ditampilkan. Prompt diakhiri `/no_think` untuk menonaktifkan mode thinking.

Untuk hama terdeteksi, narasi mencakup 5 bagian: mengenal hama, interpretasi hasil AI, panduan pestisida, pengendalian PHT, dan waktu terbaik bertindak.

---

## Dependensi

| Package | Fungsi |
|---|---|
| `material_ui ^1.1.0` | Material 3 UI (Flutter ≥3.47.0) |
| `flutter_onnxruntime ^1.3.1` | ONNX Runtime inference |
| `image_picker ^1.1.2` | Akses kamera & galeri |
| `image ^4.3.0` | Decode & resize gambar (center-crop → 224×224) |
| `http ^1.2.2` | HTTP request ke Groq API |
| `csv ^6.0.0` | Parsing data pestisida CSV |
| `flutter_markdown ^0.7.4` | Render output markdown dari LLM |

---

## Assets

```
assets/
├── models/
│   ├── mobilenet_v3_small_fp8.onnx
│   ├── mobilenet_v3_small_fp16.onnx
│   ├── mobilenet_v3_small_fp32.onnx
│   ├── mobilenet_v3_small_int8.onnx
│   ├── mobilenet_v3_small_int16.onnx
│   └── mobilenet_v3_small_int32.onnx
├── labels.json                  # Urutan label output model
└── dataset/
    └── pesticide.csv            # Data pestisida terdaftar Kementan RI
```

### Format `pesticide.csv`

Kolom penting: `product_name`, `formulation`, `ingredient_name`, `ingredient_concentration`, `ingredient_unit`, `nama_komoditas`, `target_pest`, `dose_value`, `dose_unit`, `registered_at`, `expired_at`.

---

## Persyaratan

- Flutter ≥ 3.47.0 / Dart ≥ 3.5.0
- Android minSdk **24** (Android 7.0+)
- Groq API Key (isi di `lib/constants.dart`)

### Permission Android

```xml
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>
<uses-permission android:name="android.permission.INTERNET"/>
```

---

## Menjalankan Proyek

```bash
# Install dependensi
flutter pub get

# Jalankan di emulator/device
flutter run -d <device-id>

# Build release APK
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

---

## Catatan Penelitian

- Aplikasi dirancang untuk **perbandingan varian kuantisasi** model ONNX pada perangkat mobile
- Confidence threshold diturunkan dari kalibrasi pada validation set — bukan nilai default
- Data pestisida bersumber dari registrasi resmi Kementan RI; hanya produk yang terdaftar dan belum expired yang ditampilkan
- LLM digunakan sebagai lapisan interpretasi, bukan sebagai pengambil keputusan klasifikasi
