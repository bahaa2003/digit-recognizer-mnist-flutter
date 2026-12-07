# Digit Recognizer — MNIST + Flutter

تطبيق Flutter بترسم فيه رقم (0–9) بصباعك، وموديل Deep Learning بيتعرف عليه **على الموبايل نفسه، من غير إنترنت**.

الموديل عبارة عن **Ensemble من 5 CNNs**، واتدرّب على داتاسيت MNIST في Google Colab، ووصلت دقته على الـ Test set لـ **99.67%**، يعني 33 غلطة بس من 10,000 صورة. بعد التدريب حوّلناه لـ **TensorFlow Lite**، وبيشتغل جوه التطبيق بمكتبة `tflite_flutter`.

![من Colab لحد الموبايل](docs/images/d1_pipeline.png)

---

## الـ Docs

| الملف | فيه إيه |
|---|---|
| [docs/01_project_files.md](docs/01_project_files.md) | شرح **كل ملف** في المشروع: بيعمل إيه، وليه موجود، وأهم سطور فيه |
| [docs/02_model_integration.md](docs/02_model_integration.md) | **إزاي ربطنا الموديل بالتطبيق** خطوة بخطوة، بأمثلة من كود Python وكود Dart |
| [docs/03_discussion_qa.md](docs/03_discussion_qa.md) | أسئلة مناقشة متوقعة عن جزء الـ Flutter والربط، وإجاباتها |

لو هتقرا حاجة واحدة بس، اقرا **02_model_integration.md**.

---

## الفكرة في 30 ثانية

```
المستخدم يرسم ─► نقط (Offsets) ─► تجهيز الصورة زي MNIST (28×28) ─► TFLite model ─► 10 احتمالات ─► الرقم الأعلى
```

1. **التدريب (Colab):** 5 موديلات CNN، كل واحد بـ seed مختلف، وبعدين نجمعهم في موديل واحد بياخد متوسط توقعاتهم. ([notebook/MNIST_Digit_Recognition_v2.ipynb](notebook/MNIST_Digit_Recognition_v2.ipynb))
2. **التصدير:** الموديل اتحول لملف `mnist_model.tflite` (حوالي 2.9 MB).
3. **التطبيق:** الملف موجود في `assets/models/`، والتطبيق بيحمّله مرة واحدة أول ما يفتح. بعد كده، كل ما المستخدم يرفع صباعه:
   - نحوّل الرسمة لصورة 28×28 شبه صور MNIST بالظبط.
   - نشغّل الموديل على الصورة.
   - نعرض الرقم، ونسبة الثقة، واحتمال كل رقم.

## النتايج

| | Accuracy على الـ Test set |
|---|---|
| v1: CNN واحد صغير | 99.40% |
| v2: كل موديل لوحده (5 موديلات) | 99.60% – 99.66% |
| **v2: Ensemble (اللي في التطبيق)** | **99.67%** |

## هيكل المشروع

```
digit_recognizer_app/
├── lib/
│   ├── main.dart                      ← نقطة البداية + الثيم
│   ├── screens/
│   │   ├── draw_screen.dart           ← الشاشة الرئيسية (الرسم + النتيجة)
│   │   └── about_screen.dart          ← شاشة "عن الموديل" (الأرقام والرسومات)
│   ├── services/
│   │   ├── digit_classifier.dart      ← بيحمّل الموديل ويشغّله (الربط مع TFLite)
│   │   └── preprocessing.dart         ← بيحوّل الرسمة لصورة 28×28 زي MNIST
│   └── widgets/
│       ├── drawing_pad.dart           ← المربع الأسود اللي بنرسم عليه
│       ├── probability_bars.dart      ← أعمدة احتمال كل رقم
│       └── model_input_preview.dart   ← بيعرض الصورة اللي دخلت الموديل فعلًا
├── assets/
│   ├── models/mnist_model.tflite      ← الموديل المدرَّب نفسه
│   └── images/*.png                   ← رسومات النتايج من الـ notebook
├── test/preprocessing_test.dart       ← اختبارات لخطوة تجهيز الصورة
├── notebook/                          ← notebook التدريب (v2)
├── docs/                              ← الشرح
├── android/                           ← إعدادات Android (minSdk 26 ...)
└── pubspec.yaml                       ← المكتبات والـ assets
```

## التشغيل

محتاج Flutter (المشروع اتعمل على 3.47) وAndroid SDK.

```bash
flutter pub get
```

```bash
flutter run
```

لبناء APK:

```bash
flutter build apk --release
```

الملف بيطلع في `build/app/outputs/flutter-apk/app-release.apk`.

لتشغيل الاختبارات:

```bash
flutter test
```

> **ملاحظة:** التطبيق محتاج Android 8.0 أو أحدث، لأن `tflite_flutter` محتاجة `minSdk 26`.

## الأدوات

| في التدريب | في التطبيق |
|---|---|
| Python, TensorFlow / Keras | Flutter / Dart |
| Google Colab (GPU) | `tflite_flutter` 0.12.1 |
| NumPy, Matplotlib, scikit-learn | Material 3 |
| TFLiteConverter | `dart:ui` (رسم الصورة وتصغيرها) |
