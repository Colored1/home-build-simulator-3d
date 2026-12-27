# BuildForge 3D — محاكي البناء والمنزل

محاكي تعليمي ثلاثي الأبعاد لبناء المنازل، يعمل على الهاتف بدون إنترنت. مبني بـ Godot 4.4 و GDScript.

## هيكل المشروع

```
project.godot              إعدادات المشروع (العربية RTL + محرك الهاتف)
export_presets.cfg         إعدادات تصدير أندرويد
icon.svg                   أيقونة مؤقتة
assets/fonts/              خط Cairo العربي (رخصة OFL)
scenes/main.tscn           المشهد الرئيسي
scripts/
  Main.gd                  يربط الأنظمة + شريط أدوات للتجربة
  core/MaterialLibrary.gd  مكتبة الخامات الواقعية (Autoload)
  building/BuildingSystem.gd  البناء متعدد الأدوار + الحفظ JSON
  building/Door.gd         فتح وإغلاق الباب
  player/FirstPersonController.gd  منظور الشخص الأول
  camera/OrbitCamera.gd    كاميرا المهندس
  ui/TouchControls.gd      عصا التحكم وسحب النظر
tests/run_tests.gd         اختبارات آلية
.github/workflows/         بناء APK تلقائياً
```

## إعداد مشروع Godot 4 للعربية والهاتف (مضبوط مسبقاً هنا)

| الإعداد في Project Settings | القيمة | السبب |
|---|---|---|
| Internationalization > Rendering > Root Node Layout Direction | Right-to-Left | ترتيب الواجهة من اليمين |
| Internationalization > Locale > Include Text Server Data | مفعّل | بيانات BiDi داخل التطبيق |
| GUI > Theme > Custom Font | Cairo.ttf | حروف عربية متصلة على كل الأجهزة |
| Rendering > Renderer > Rendering Method | mobile | أداء الهاتف |
| Rendering > Textures > Import ETC2 ASTC | مفعّل | مطلوب لأندرويد |
| Display > Window > Stretch Mode / Aspect | canvas_items / expand | يناسب كل الشاشات |
| Display > Window > Handheld > Orientation | Sensor Landscape | وضع أفقي |

## الحصول على ملف APK

1. افتح تبويب **Actions** في المستودع.
2. اضغط على آخر تشغيل ناجح (علامة خضراء).
3. من أسفل الصفحة نزّل **BuildForge3D-apk**، ثم فك الضغط وثبّت الملف.

## طريقة اللعب

- **البناء:** اختر أداة من الأسفل ثم المس الأرض. إصبع للدوران، إصبعان للتكبير والتحريك.
- **الأدوار:** زر اسم الدور في الأعلى ينقلك بين الأرضي والثاني والسطح.
- **التجول:** زر «تجوّل بالداخل»، ثم العصا للمشي والسحب للنظر. امشِ نحو الدرج لتصعد.
- **على الحاسوب:** WASD للمشي.

## الاختبار

```
godot --headless --import
godot --headless --script res://tests/run_tests.gd
```

## المرحلة القادمة

واجهة المستخدم الكاملة، كتالوج الأثاث، القوالب الجاهزة، الإضاءات ليلاً ونهاراً، وصورة المنزل للمشاركة.
