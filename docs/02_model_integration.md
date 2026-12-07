# إزاي ربطنا الموديل بالتطبيق

الملف ده بيشرح الطريق كله، من آخر cell في Colab لحد الرقم اللي بيظهر على الشاشة، مع الكود في كل خطوة.

![جوه التطبيق](images/d5_app_flow.png)

---

## الفكرة الأساسية: "العقد" بين الموديل والتطبيق

الموديل والتطبيق اتكتبوا بلغتين مختلفتين: Python وDart. علشان يشتغلوا مع بعض، لازم يتفقوا على **3 حاجات بالظبط**. دي أهم حاجة في الربط كله، ولو حاجة منهم اختلفت هتحصل واحدة من اتنين: يا إما التطبيق يقع، يا إما يشتغل ويدي نتايج غلط.

| | الاتفاق | في Colab (Python) | في Flutter (Dart) |
|---|---|---|---|
| **① شكل الـ Input** | `[1, 28, 28, 1]` float32 | `tf.keras.Input(shape=(28, 28, 1))` | `List.generate(28, (y) => List.generate(28, (x) => [pixel]))` جوه `[ ... ]` |
| **② قيم الـ Input** | بكسلات **0..255**، رقم **أبيض** على **أسود**، متسنتر زي MNIST | صور MNIST الأصلية، والموديل جواه `Rescaling(1/255)` | `strokesToMnist()` بترجّع 0..255 بنفس شكل MNIST |
| **③ شكل الـ Output** | `[1, 10]` float32، احتمال لكل رقم من 0 لـ 9 | `Dense(10, activation="softmax")` ثم `Average` | `[List<double>.filled(10, 0)]` |

الكود اللي في Flutter جوه `digit_classifier.dart` مكتوب فيه العقد ده كتعليق:

```dart
/// Model contract (same as in the notebook):
///   input  [1, 28, 28, 1] float32, pixels 0..255, white digit on black
///   output [1, 10] float32, probabilities for digits 0..9
```

---

## الخطوة 1 في Colab: تصدير الموديل

### 1-أ: الـ Rescaling جوه الموديل نفسه

في الـ notebook، أول طبقة بعد الـ Input هي:

```python
inputs = tf.keras.Input(shape=(28, 28, 1), name="image")
x = layers.Rescaling(1. / 255)(inputs)      # ← القسمة على 255 جوه الموديل
x = conv_block(x, 32, 0.2)
...
```

**ليه عملناها كده؟** لأن الموديل نفسه بيقسم على 255، فالتطبيق مش محتاج يعرف إن فيه تطبيع (normalization) أصلًا. يبعت البكسلات خام من 0 لـ 255 وخلاص. كده قفلنا باب غلطة مشهورة جدًا: إن التطبيق يقسم على 255 مرة، والموديل يقسم مرة كمان، فالصورة كلها تبقى قريبة من الصفر والموديل يدي نتايج عشوائية.

### 1-ب: نجمع الـ 5 موديلات في موديل واحد

![Ensemble](images/d4_ensemble.png)

```python
inp = tf.keras.Input(shape=(28, 28, 1), name="image")
avg = layers.Average(name="predictions")([m(inp) for m in models])
ensemble = tf.keras.Model(inp, avg, name="mnist_ensemble")
```

بدل ما نحط 5 ملفات في التطبيق ونشغّلهم ونحسب المتوسط في Dart، عملنا **موديل واحد** جواه الـ 5 موديلات وطبقة `Average`. فالتطبيق بيشغّل ملف واحد ويستلم النتيجة النهائية على طول. ومن ناحية التطبيق، مفيش أي فرق بين CNN واحد و Ensemble من 5.

### 1-ج: التحويل لـ TFLite

```python
ensemble.export("saved_model", verbose=False)                        # ① SavedModel
converter = tf.lite.TFLiteConverter.from_saved_model("saved_model")  # ② المحوّل
converter.optimizations = [tf.lite.Optimize.DEFAULT]                 # ③ تصغير الحجم
tflite_model = converter.convert()
with open("mnist_model.tflite", "wb") as f:                          # ④ نحفظ الملف
    f.write(tflite_model)
```

| | ليه |
|---|---|
| **ليه TFLite مش `.keras`؟** | ملف `.keras` محتاج TensorFlow كامل (مئات الميجا) ومحتاج Python. أما TFLite فنسخة مخصوصة للموبايل: صغيرة، وسريعة، وبتشتغل من غير Python |
| **`Optimize.DEFAULT`** | بيخزّن الـ weights بدقة أقل (8-bit بدل 32-bit). علشان كده الملف بقى حوالي **2.9 MB** بدل حوالي 11 MB (5 × 586,282 parameter × 4 bytes) |
| **ليه `export` الأول؟** | في Keras 3، التحويل من SavedModel هو الطريقة الأضمن |

### 1-د: نتأكد إن التحويل مبوّظش حاجة

قبل ما ننقل الملف للتطبيق، شغّلناه في Colab نفسه على كل الـ 10,000 صورة test:

```python
interpreter = tf.lite.Interpreter(model_path="mnist_model.tflite")
interpreter.allocate_tensors()
inp_d = interpreter.get_input_details()[0]
out_d = interpreter.get_output_details()[0]
print("Input:", inp_d["shape"], inp_d["dtype"], "| Output:", out_d["shape"])
# Input: [ 1 28 28  1] float32 | Output: [ 1 10]      ← ده "العقد"

for j in range(len(x_test)):
    interpreter.set_tensor(inp_d["index"], x_test[j:j+1])   # صورة 0..255 خام
    interpreter.invoke()
    ...
```

السطر ده بيطبع **العقد** بنفسه: input شكله `[1, 28, 28, 1]` ونوعه float32، وoutput شكله `[1, 10]`. ولاحظ إننا بعتنالُه `x_test` **من غير قسمة على 255**، ونفس الكلام بيحصل في التطبيق. والـ cell دي بتقارن دقة ملف TFLite بدقة موديل Keras، علشان نتأكد إن التحويل مبوّظش حاجة.

> لاحظ إن كود Python هنا وكود Dart في الخطوة 3 **بيعملوا نفس الحاجة بالظبط**: يحمّلوا الملف، ويحطوا صورة، ويشغّلوا، ويقروا 10 أرقام.

---

## الخطوة 2: نحط الموديل في التطبيق

1. نزّلنا `mnist_model.tflite` من Drive، وحطيناه في `assets/models/`.
2. سجّلناه في `pubspec.yaml` علشان يتحط جوه الـ APK:

```yaml
dependencies:
  tflite_flutter: ^0.12.1

flutter:
  assets:
    - assets/models/mnist_model.tflite
```

**`tflite_flutter`** هي المكتبة اللي بتشغّل ملفات `.tflite` من Dart. جواها محرك TensorFlow Lite الأصلي (مكتوب بـ C++)، وبتكلّمه من Dart مباشرة. علشان كده محتاجة `minSdk = 26` في Android.

---

## الخطوة 3 في Flutter: تحميل الموديل وتشغيله

كل الكود ده في [`lib/services/digit_classifier.dart`](../lib/services/digit_classifier.dart).

### 3-أ: التحميل (مرة واحدة)

```dart
static const modelAsset = 'assets/models/mnist_model.tflite';
Interpreter? _interpreter;

Future<void> load() async {
  _interpreter ??= await Interpreter.fromAsset(modelAsset);
}
```

- `Interpreter`: ده "المشغّل" اللي بيقرا الموديل ويشغّله. هو نفسه `tf.lite.Interpreter` اللي استخدمناه في Colab.
- `??=`: لو الموديل متحمّل قبل كده، منحمّلوش تاني.
- الدالة دي بتتنادى من `initState` في `DrawScreen`، يعني مرة واحدة بس أول ما الشاشة تفتح.

### 3-ب: التوقع

```dart
Future<Prediction?> predict(List<List<Offset>> strokes) async {
  final interpreter = _interpreter;
  if (interpreter == null) return null;              // الموديل لسه متحمّلش

  // ① الرسمة ← 784 رقم (0..255) بنفس شكل MNIST
  final pixels = await strokesToMnist(strokes);
  if (pixels == null) return null;                    // مفيش رسمة

  // ② نرتب الـ 784 رقم في الشكل اللي الموديل مستنيه: [1][28][28][1]
  final input = [
    List.generate(28, (y) =>
      List.generate(28, (x) => [pixels[y * 28 + x]]),
    ),
  ];

  // ③ مكان فاضي للنتيجة بشكل [1][10]
  final output = [List<double>.filled(10, 0)];

  // ④ شغّل الموديل
  interpreter.run(input, output);

  // ⑤ أعلى احتمال = الرقم المتوقع (argmax)
  final probs = output.first;
  var best = 0;
  for (var i = 1; i < probs.length; i++) {
    if (probs[i] > probs[best]) best = i;
  }
  return Prediction(digit: best, confidence: probs[best],
                    probabilities: List.unmodifiable(probs), modelInput: pixels);
}
```

#### ② ليه الـ input متداخل بالشكل ده؟

الموديل مستني tensor شكله `[1, 28, 28, 1]`. معنى كل رقم:

| البُعد | القيمة | معناه |
|---|---|---|
| 1 | `1` | **Batch**: بنبعت صورة واحدة في المرة |
| 2 | `28` | **الصفوف** (y) |
| 3 | `28` | **الأعمدة** (x) |
| 4 | `1` | **القنوات**: قناة واحدة لأن الصورة رمادي، مش RGB |

فبنبني list جواها list جواها list جواها رقم:

```
input = [                          ← batch (1)
  [                                ← 28 صف
    [ [0.0], [0.0], ..., [0.0] ],  ← كل صف فيه 28 بكسل، وكل بكسل [قيمته]
    [ [0.0], [12.5], ..., [0.0] ],
    ...
  ]
]
```

و`pixels[y * 28 + x]`: الـ 784 رقم متخزنين ورا بعض صف صف (row-major). فالبكسل اللي في الصف `y` والعمود `x` مكانه `y * 28 + x`. مثلًا البكسل (صف 2، عمود 5) مكانه `2 × 28 + 5 = 61`.

#### ③ ليه بنجهّز الـ output قبل التشغيل؟

`interpreter.run` مش بترجّع قيمة. هي **بتكتب النتيجة جوه الـ list اللي إحنا بنديهالها**، فلازم نجهّزلها مكان بنفس الشكل `[1][10]`. بعد ما تشتغل، `output` بيبقى شكله كده:

```
output = [[0.001, 0.002, 0.003, 0.950, 0.004, 0.010, 0.001, 0.020, 0.005, 0.004]]
                                  ↑
                        رقم 3 احتماله 95% ← ده التوقع
```

#### ⑤ ليه الاحتمالات مجموعها 1؟

لأن آخر طبقة في كل CNN هي `Softmax`، ومتوسط 5 توزيعات احتمالية بيطلع برضه توزيع احتمالي. علشان كده بنقدر نعرضها كنسب مئوية في `ProbabilityBars`.

### 3-ج: التنضيف

```dart
void dispose() {
  _interpreter?.close();   // بيحرر الذاكرة اللي محرك TFLite حاجزها
  _interpreter = null;
}
```

---

## الخطوة 4: تجهيز الرسمة (أهم خطوة في الدقة)

الموديل اتدرب على صور MNIST بس. لو الصورة اللي داخلة شكلها مختلف عن MNIST، الموديل هيغلط حتى لو دقته 99.67%. علشان كده [`strokesToMnist`](../lib/services/preprocessing.dart) بتعمل نفس اللي MNIST عمله في صوره:

```
رسمة المستخدم (مثلًا 350×350، الرقم صغير في الركن)
   │
   ├─ ① نلاقي حدود الرقم (bounding box)
   ├─ ② نكبّره يدخل في 20×20 ونحطه في نص Canvas أسود (بنرسم على 280×280 علشان النعومة)
   ├─ ③ نصغّر 280×280 → 28×28 (متوسط كل 10×10 بكسل)
   └─ ④ نزقّه لحد ما مركز الكتلة يبقى في (14, 14)
   │
   ▼
784 رقم من 0 لـ 255، أبيض على أسود ← نفس شكل صور MNIST
```

المقارنة دي بتوضح كل خطوة بتعالج إيه:

| من غير الخطوة دي | اللي هيحصل |
|---|---|
| ① و ② (التكبير) | الرقم المرسوم صغير بيبقى نقطة صغيرة في الصورة، والموديل مش هيعرفه |
| الخلفية السودا | MNIST أبيض على أسود. لو اتعكس اللون، الموديل هيشوف حاجة عمره ما شافها |
| ③ (التصغير بالمتوسط) | الحواف هتبقى حادة (0 أو 255 بس)، أما MNIST فحوافه رمادي ناعمة |
| ④ (مركز الكتلة) | الرقم ممكن يبقى مزحوم لجنب، وصور MNIST كلها متسنترة بالطريقة دي |

**سُمك الخط** كمان مهم: `strokeWidth = 24` على الـ 280×280 يعني حوالي 2.4 بكسل بعد التصغير، وده قريب من سُمك القلم في MNIST.

ولما تيجي تختبر التطبيق، بص على **"Model input"** اللي جنب النتيجة. ده بالظبط اللي الموديل شافه. لو شكله شبه رقم MNIST، يبقى التجهيز شغال صح.

---

## الصورة الكاملة: إيه اللي بيحصل من لمسة الصباع للنتيجة

```
DrawingPad                     DrawScreen                  DigitClassifier              preprocessing
──────────                     ──────────                  ───────────────              ─────────────
onPanStart ──────────────────► _strokes.add([p])
onPanUpdate (×كتير) ─────────► _strokes.last.add(p)
onPanEnd ────────────────────► _predict()
                                 └──► predict(_strokes) ──► strokesToMnist(strokes) ──► 784 رقم (0..255)
                                                            input  [1][28][28][1] ◄─────┘
                                                            interpreter.run(input, output)
                                                            output [1][10]
                                                            argmax → Prediction
                                 setState(_prediction) ◄────┘
                                 └──► يعرض: الرقم + الثقة + Model input + الأعمدة
```

---

## لو حبيت تغيّر الموديل

مثلًا لو دربت موديل أحسن، أو موديل Fashion-MNIST:

1. صدّره من Colab بنفس الكود في الخطوة 1-ج.
2. اطبع `get_input_details()` و `get_output_details()` واتأكد إن الشكل `[1, 28, 28, 1]` و`[1, 10]`.
3. اتأكد إن الموديل فيه `Rescaling(1/255)` جواه. لو مفيهوش، لازم تقسم على 255 في Dart قبل `run`.
4. استبدل `assets/models/mnist_model.tflite` بالملف الجديد بنفس الاسم.
5. `flutter run`. مفيش أي سطر Dart محتاج يتغير.

ولو شكل الـ input أو الـ output اتغير (مثلًا صور ملونة `[1, 32, 32, 3]`، أو 5 classes)، يبقى لازم تعدّل `input` و`output` في `predict()` وتعدّل `strokesToMnist`.

---

## أخطاء ممكن تحصل في الربط، ومعناها

| العَرَض | السبب الغالب |
|---|---|
| `Could not load the model: Unable to load asset` | الموديل مش متسجل في `pubspec.yaml`، أو اسمه/مكانه غلط |
| `Bad state: failed precondition` أو خطأ في الـ shape وقت `run` | شكل `input` أو `output` في Dart مش مطابق للموديل |
| التطبيق شغال بس بيتوقع نفس الرقم دايمًا | غالبًا القيم مقسومة على 255 مرتين، أو الألوان معكوسة (أسود على أبيض) |
| بيغلط في الأرقام الصغيرة أو اللي في الركن | خطوة التكبير/التسنتر في `strokesToMnist` مش شغالة |
| البناء بيفشل بـ `Inconsistent JVM Target Compatibility` | ناقص سطر `kotlin.jvm.target.validation.mode=warning` في `android/gradle.properties` |
| البناء بيفشل بسبب `minSdk` | لازم `minSdk = 26` في `android/app/build.gradle.kts` |
