# شرح كل ملف في المشروع

الملف ده بيمشي على كل ملف في المشروع: بيعمل إيه، وليه موجود، وأهم حتة فيه.

الملفات مقسومة على 3 طبقات، وكل طبقة ليها شغلانة واحدة:

| الطبقة | الفولدر | الشغلانة |
|---|---|---|
| **Screens** | `lib/screens/` | الشاشات اللي المستخدم بيشوفها، وبتربط كل حاجة ببعض |
| **Widgets** | `lib/widgets/` | قطع واجهة صغيرة بنعيد استخدامها (مربع الرسم، الأعمدة، المعاينة) |
| **Services** | `lib/services/` | "المخ": تجهيز الصورة وتشغيل الموديل. **مفيهاش أي واجهة** |

ليه قسّمناها كده؟ علشان كود الموديل يبقى منفصل عن كود الواجهة. لو حبينا نغيّر شكل الشاشة مش هنلمس الموديل، ولو غيّرنا الموديل مش هنلمس الشاشة.

```
main.dart
   └── DrawScreen ───────────────► AboutScreen
         ├── DrawingPad            (الرسم)
         ├── ProbabilityBars       (النتيجة)
         ├── ModelInputPreview     (النتيجة)
         └── DigitClassifier       (الموديل)
               └── strokesToMnist  (تجهيز الصورة)
```

---

## 1. `lib/main.dart`: نقطة البداية

أول ملف بيشتغل لما التطبيق يفتح. بيعمل حاجتين بس:

1. يشغّل التطبيق: `runApp(...)`.
2. يحدد الثيم والشاشة الأولى.

```dart
void main() => runApp(const DigitRecognizerApp());

MaterialApp(
  title: 'Digit Recognizer',
  theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo), useMaterial3: true),
  darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo, brightness: Brightness.dark), useMaterial3: true),
  home: const DrawScreen(),   // ← أول شاشة
);
```

- `ColorScheme.fromSeed`: بنديله لون واحد (Indigo)، وهو بيطلّع منه كل ألوان التطبيق بشكل متناسق.
- `darkTheme`: لو الموبايل على الوضع الليلي، التطبيق بيقلب لوحده.

---

## 2. `lib/screens/draw_screen.dart`: الشاشة الرئيسية

دي أهم شاشة، وهي اللي بتربط كل القطع ببعض. هي `StatefulWidget` لأنها بتحتفظ بحاجات بتتغير، وهي دي:

```dart
final _classifier = DigitClassifier();      // الموديل
final List<List<Offset>> _strokes = [];      // الرسمة: قائمة خطوط، وكل خط قائمة نقط
Prediction? _prediction;                     // آخر نتيجة
String? _error;                              // لو الموديل فشل يتحمّل
```

**إزاي الرسمة بتتخزن؟** كل مرة تحط صباعك وترفعه ده "خط" (stroke). الخط عبارة عن نقط `Offset(x, y)`. فرقم زي 4 ممكن يبقى خطين:

```
_strokes = [
  [Offset(40,20), Offset(40,60), Offset(90,60)],   // الخط الأول
  [Offset(80,20), Offset(80,120)],                 // الخط التاني
]
```

### دورة حياة الشاشة

```dart
@override
void initState() {
  super.initState();
  _classifier.load().then((_) {           // ① حمّل الموديل مرة واحدة أول ما الشاشة تفتح
    if (mounted) setState(() {});
  }).catchError((Object e) {
    if (mounted) setState(() => _error = 'Could not load the model: $e');
  });
}

@override
void dispose() {
  _classifier.dispose();                  // ② اقفل الموديل وحرر الذاكرة لما الشاشة تتقفل
  super.dispose();
}
```

بنحمّل الموديل **مرة واحدة بس** في `initState`، مش مع كل توقع. التحميل تقيل نسبيًا (لازم يقرا 3 MB)، أما التوقع نفسه فبياخد ميلي ثواني.

### التوقع

```dart
DrawingPad(
  strokes: _strokes,
  onStrokeStart:  (p) => setState(() => _strokes.add([p])),     // صباع نزل → خط جديد
  onStrokeUpdate: (p) => setState(() => _strokes.last.add(p)),  // صباع بيتحرك → نقطة جديدة
  onStrokeEnd: _predict,                                        // صباع اترفع → توقّع
),

Future<void> _predict() async {
  final result = await _classifier.predict(_strokes);
  if (mounted) setState(() => _prediction = result);
}
```

يعني مفيش زرار "توقّع". أول ما ترفع صباعك، الموديل بيتوقع على طول. ولو رسمت خط تاني، بيتوقع تاني على الرسمة كلها.

### الزراير

- **Undo:** بيشيل آخر خط. لو لسه فيه رسمة بيتوقع تاني، ولو الرسمة فضيت بيمسح كل حاجة.
- **Clear:** بيمسح الرسمة والنتيجة.
- الزرارين بيبقوا مقفولين (`onPressed: null`) لو مفيش رسمة.

### كارت النتيجة (`_buildResult`)

بيعرض حالة من أربعة، بالترتيب ده:

| الحالة | المعروض |
|---|---|
| الموديل فشل يتحمّل | كارت أحمر فيه رسالة الخطأ |
| الموديل لسه بيتحمّل | دايرة تحميل |
| مفيش رسمة | "The prediction will appear here." |
| فيه نتيجة | الرقم الكبير + نسبة الثقة + الصورة اللي دخلت الموديل + أعمدة الاحتمالات |

ولو الثقة أقل من 60%، بنكتب تحذير إن الموديل مش متأكد:

```dart
final unsure = p.confidence < 0.6;
...
if (unsure) Text('Not sure. Try drawing it bigger and clearer.')
```

---

## 3. `lib/screens/about_screen.dart`: شاشة "عن الموديل"

بتفتح من أيقونة ⓘ اللي فوق. كلها معلومات ثابتة، ومفيهاش أي منطق:

- **3 كروت أرقام:** `99.67%` دقة، و`33` غلطة من 10,000، و`Offline`.
- **أقسام نصية:** الداتاسيت، وشكل الموديل، وإزاي الرسمة بتتجهز.
- **4 رسومات** طالعة من الـ notebook نفسه: مقارنة الموديلات بالـ Ensemble، ومنحنيات التدريب، والـ Confusion Matrix، وأمثلة من أخطاء الموديل.

الرسومات بتتعرض بـ `Image.asset('assets/images/...')`. علشان كده لازم تكون متسجلة في `pubspec.yaml`.

---

## 4. `lib/services/digit_classifier.dart`: الكلاس اللي بيكلّم الموديل ⭐

ده الملف اللي فيه **الربط الفعلي** مع TFLite. كل الكود اللي بيعرف حاجة عن الموديل موجود هنا بس.

### `Prediction`: شكل النتيجة

```dart
class Prediction {
  final int digit;                 // الرقم المتوقع 0..9
  final double confidence;         // احتماله 0..1
  final List<double> probabilities;// احتمال كل رقم من الـ 10
  final Float32List modelInput;    // الصورة 28×28 اللي دخلت الموديل (علشان نعرضها)
}
```

### `DigitClassifier`: 3 دوال

| الدالة | بتعمل إيه |
|---|---|
| `load()` | تحمّل `mnist_model.tflite` من الـ assets وتعمل منه `Interpreter` |
| `predict(strokes)` | الرسمة → صورة 28×28 → الموديل → `Prediction` |
| `dispose()` | تقفل الـ Interpreter وتحرر الذاكرة |

الشرح الكامل لـ `predict` موجود في [02_model_integration.md](02_model_integration.md).

---

## 5. `lib/services/preprocessing.dart`: تحويل الرسمة لصورة MNIST ⭐

فيه دالة واحدة:

```dart
Future<Float32List?> strokesToMnist(List<List<Offset>> strokes)
```

بتاخد النقط اللي المستخدم رسمها، وترجّع **784 رقم** (28×28)، كل رقم من 0 لـ 255. ولو مفيش رسمة بترجّع `null`.

**ليه الملف ده مهم جدًا؟** الموديل اتدرب على صور MNIST، وصور MNIST ليها شكل معيّن:

- رقم **أبيض** على خلفية **سودا**.
- الرقم متصغّر علشان يدخل في مربع **20×20**.
- الرقم في نص صورة **28×28**، ومتسنتر بـ **مركز الكتلة** (center of mass).

لو بعتنا الرسمة زي ما هي، مثلًا رقم صغير في ركن المربع، الموديل هيشوف حاجة عمره ما شافها، والدقة هتقع جامد. علشان كده الدالة بتعيد نفس خطوات MNIST بالظبط، في 4 خطوات:

| # | الخطوة | الكود |
|---|---|---|
| 1 | نلاقي حدود الرسمة (أصغر وأكبر x و y) | `minX, maxX, minY, maxY` |
| 2 | نرسمها تاني متكبّرة/متصغّرة تدخل في 20×20، على Canvas أسود 280×280 (10 أضعاف المقاس النهائي، علشان الخطوط تطلع ناعمة) | `canvas.scale(scale)` و`canvas.drawPath(path, pen)` |
| 3 | نصغّر الـ 280×280 لـ 28×28: كل مربع 10×10 بيبقى بكسل واحد قيمته متوسطهم | `sum / 100.0` |
| 4 | نحسب مركز الكتلة ونزقّ الصورة لحد ما يبقى في النص (14, 14) | `shiftX = (14 - cx / total).round()` |

مثال على الخطوة 4، مركز الكتلة:

```dart
for (var y = 0; y < 28; y++) {
  for (var x = 0; x < 28; x++) {
    final v = small[y * 28 + x];   // سطوع البكسل
    total += v;
    cx += v * (x + 0.5);           // البكسلات الفاتحة "بتشد" المركز ناحيتها
    cy += v * (y + 0.5);
  }
}
final shiftX = (14 - cx / total).round();   // قد إيه نزق الصورة يمين/شمال
final shiftY = (14 - cy / total).round();   // قد إيه نزقها فوق/تحت
```

> **ملحوظة:** القيم بتطلع **من 0 لـ 255**، مش من 0 لـ 1. ده مقصود، لأن الموديل نفسه جواه طبقة `Rescaling(1/255)` بتقسم لوحدها. تفاصيل أكتر في ملف الربط.

---

## 6. `lib/widgets/drawing_pad.dart`: مربع الرسم

مربع أسود (`AspectRatio(aspectRatio: 1)`) بحواف مدورة. فيه جزئين:

**① `GestureDetector`: بيلقط حركة الصباع**

```dart
GestureDetector(
  onPanStart:  (d) => onStrokeStart(clamp(d.localPosition)),   // صباع نزل
  onPanUpdate: (d) => onStrokeUpdate(clamp(d.localPosition)),  // صباع بيتحرك
  onPanEnd:    (_) => onStrokeEnd(),                           // صباع اترفع
  ...
)
```

- `localPosition`: مكان الصباع بالنسبة للمربع نفسه، مش للشاشة كلها.
- `clamp`: لو الصباع خرج بره المربع، بنرجّع النقطة لحد الحافة.

**② `CustomPaint` + `_StrokePainter`: بيرسم الخطوط**

بيرسم كل خط كـ `Path` أبيض، وسُمكه `size.width / 16`. السُمك ده نسبة من حجم المربع، علشان الخط يبقى بنفس النسبة على أي موبايل. ولو الخط نقطة واحدة (لمسة من غير حركة) بيرسمها دايرة.

الـ Widget ده `StatelessWidget`. هو مش بيحتفظ بالرسمة، هو بيبلّغ الشاشة بس عن طريق الـ callbacks، والشاشة هي اللي بتخزن. ده اسمه **"Lifting state up"**.

---

## 7. `lib/widgets/probability_bars.dart`: أعمدة الاحتمالات

10 أعمدة، عمود لكل رقم من 0 لـ 9:

- ارتفاع العمود = `2 + 80 * p`، يعني احتمال 100% يبقى 82 بكسل.
- العمود الفايز بلون الثيم الأساسي، والباقي رمادي.
- النسبة المئوية بتظهر فوق العمود بس لو أكبر من 1%، علشان الشكل ميتزحمش.
- `AnimatedContainer`: العمود بيطلع وينزل بأنيميشن 300ms لما النتيجة تتغير.

الأعمدة دي بتوضح إن الموديل **مش بيقول رقم وخلاص**. هو بيدي احتمال لكل رقم (ناتج الـ Softmax)، ومجموعهم كلهم 100%.

---

## 8. `lib/widgets/model_input_preview.dart`: الصورة اللي الموديل شافها

بيرسم الـ 784 رقم كمربعات رمادي (0 = أسود، 255 = أبيض):

```dart
final v = pixels[y * 28 + x].clamp(0, 255).round();
paint.color = Color.fromARGB(255, v, v, v);
canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell + 0.5, cell + 0.5), paint);
```

**فايدته:** بيورّينا بالظبط الصورة اللي دخلت الموديل بعد التجهيز. لو الموديل غلط، نقدر نعرف السبب: هل الرسمة نفسها كانت وحشة، ولا التجهيز بوّظها؟ وكمان مفيد جدًا في المناقشة، علشان نوضح إن الرسمة بتتحول لصورة شبه MNIST.

> `cell + 0.5`: بنكبّر المربع نص بكسل علشان ميبانش خطوط رفيعة بين المربعات.

---

## 9. `assets/`: الملفات اللي بتتحط جوه التطبيق

| الملف | إيه ده |
|---|---|
| `assets/models/mnist_model.tflite` | **الموديل المدرَّب نفسه**: الـ 5 CNNs + طبقة الـ Average، كلهم في ملف واحد. ده ملف الـ Colab اللي اسمه `mnist_model.tflite` بالظبط |
| `assets/images/ensemble_comparison.png` | مقارنة دقة كل موديل لوحده بالـ Ensemble |
| `assets/images/training_curves.png` | منحنيات الـ accuracy والـ loss أثناء التدريب |
| `assets/images/confusion_matrix.png` | الـ Confusion Matrix على الـ Test set |
| `assets/images/errors.png` | أمثلة من الصور اللي الموديل غلط فيها |

كل الصور دي طالعة من الـ notebook، ومش معمولة بإيدينا.

---

## 10. `pubspec.yaml`: المكتبات والـ assets

أهم سطرين اتضافوا على ملف Flutter الافتراضي:

```yaml
dependencies:
  tflite_flutter: ^0.12.1        # ← المكتبة اللي بتشغّل ملفات .tflite

flutter:
  assets:
    - assets/models/mnist_model.tflite   # ← من غير السطر ده، الموديل مش هيتحط في الـ APK
    - assets/images/
```

لو نسينا نسجّل الموديل في `assets`، التطبيق هيتبني عادي، بس `Interpreter.fromAsset` هيفشل وقت التشغيل، والشاشة هتعرض رسالة الخطأ.

---

## 11. `android/`: إعدادات Android

أغلب الفولدر ده Flutter عامله لوحده. غيّرنا فيه 3 حاجات بس:

| الملف | التغيير | ليه |
|---|---|---|
| `android/app/build.gradle.kts` | `minSdk = 26` | `tflite_flutter` محتاجة Android 8.0 أو أحدث |
| `android/gradle.properties` | `kotlin.jvm.target.validation.mode=warning` | مكتبة `tflite_flutter` بتبني Java على إصدار 11 وKotlin على 17، فالبناء كان بيفشل. السطر ده بيخلي عدم التطابق تحذير بدل خطأ |
| `android/app/src/main/AndroidManifest.xml` | `android:label="Digit Recognizer"` | اسم التطبيق اللي بيظهر على الموبايل |

**مش محتاجين صلاحية إنترنت**، لأن الموديل بيشتغل على الموبايل نفسه.

---

## 12. `test/preprocessing_test.dart`: الاختبارات

اختبارين لدالة `strokesToMnist`:

1. **رسمة فاضية ترجّع `null`.**
2. **خط "1" صغير في ركن المربع:** بنتأكد إن الدالة:
   - رجّعت 784 رقم، كلهم بين 0 و 255.
   - حطت مركز الكتلة في النص، حوالين (14, 14).
   - كبّرت الخط لحد ما بقى طوله حوالي 20 بكسل، زي MNIST.

```dart
expect(cx / total, closeTo(14, 1));          // في النص أفقيًا
expect(cy / total, closeTo(14, 1));          // في النص رأسيًا
expect(maxY - minY, inInclusiveRange(17, 22)); // اتكبّر لمقاس MNIST
```

للتشغيل: `flutter test`.

---

## 13. `notebook/MNIST_Digit_Recognition_v2.ipynb`: notebook التدريب

ده الـ notebook اللي اتدرب بيه الموديل على Colab. آخر cells فيه هي اللي طلّعت ملف `mnist_model.tflite`. شرحه في [02_model_integration.md](02_model_integration.md#الخطوة-1-في-colab-تصدير-الموديل).

> النسخة دي من غير outputs. النسخة المتشغّلة اللي فيها النتايج موجودة على Google Drive.

---

## ملفات مش محتاج تفتحها

| الملف | إيه ده |
|---|---|
| `pubspec.lock` | الإصدارات بالظبط لكل مكتبة. بيتعمل أوتوماتيك، وبنرفعه علشان كل الفريق يبني بنفس الإصدارات |
| `analysis_options.yaml` | قواعد الـ linter (`flutter analyze`) |
| `.metadata` | معلومات Flutter عن المشروع |
| `ios/` | إعدادات iOS (الافتراضية، مجربناش عليه) |
| `android/gradle/wrapper/` | إعدادات أداة بناء Android (Gradle) |
