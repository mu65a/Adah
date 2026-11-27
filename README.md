# تطبيق «عادة» (Flutter / Dart)

تطبيق يساعد على الإقلاع عن العادة السيئة عبر **خطة التزام** (أسبوع، شهر، 3 أشهر، سنة، أو مدة مخصصة)
مع **إشعارات تحفيزية وتذكيرية** في الأوقات التي يحددها المستخدم. عند الانتكاسة تعود الخطة من البداية.

## المزايا
- اختيار الخطة: 7 / 14 / 30 / 90 / 180 / 365 يوم أو مدة مخصصة.
- عدّاد أيام وحلقة تقدم وعدد الأيام المتبقية.
- زر «انتكست؟ ابدأ من جديد» يعيد الخطة من الصفر ويسجل عدد الانتكاسات وأفضل سلسلة.
- إشعارات يومية بأوقات يحددها المستخدم (حتى 6 أوقات) برسائل متنوعة + «باقي X يوم».
- إمكانية إضافة رسائل تحفيزية شخصية.
- إشعار تهنئة عند إتمام الخطة.
- عنوان الإشعار «عادة» ومحتواه عام ومحايد لحماية الخصوصية.
- واجهة عربية RTL ووضع فاتح/داكن.

## طريقة التشغيل

لأن مجلدات المنصات (android/ios) تُولَّد بأمر Flutter، افعل التالي:

```bash
flutter create --project-name adah --org com.example adah_app
cd adah_app
# انسخ pubspec.yaml ومجلد lib/ من هذا المشروع فوق الموجودين
flutter pub get
flutter run
```

## إعداد أندرويد (مهم لعمل الإشعارات)

**1) `android/app/build.gradle` (أو `build.gradle.kts`)** — تفعيل desugaring:

```gradle
android {
    compileOptions {
        coreLibraryDesugaringEnabled true
        sourceCompatibility JavaVersion.VERSION_11
        targetCompatibility JavaVersion.VERSION_11
    }
}
dependencies {
    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'
}
```

**2) `android/app/src/main/AndroidManifest.xml`**

داخل `<manifest>` وقبل `<application>`:

```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
<uses-permission android:name="android.permission.VIBRATE"/>
```

داخل `<application>` (وغيّر `android:label` إلى `عادة`):

```xml
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
    <intent-filter>
        <action android:name="android.intent.action.BOOT_COMPLETED"/>
        <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
        <action android:name="android.intent.action.QUICKBOOT_POWERON" />
        <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
    </intent-filter>
</receiver>
```

## ملاحظات
- تُجدول الإشعارات لأقرب 30 يومًا وتُجدَّد تلقائيًا كلما فُتح التطبيق، لذا يُنصح بفتحه مرة أسبوعيًا على الأقل.
- بعض الأجهزة (شاومي، هواوي، أوبو...) تقتل التطبيقات في الخلفية؛ فعّل «التشغيل التلقائي» واستثناء التطبيق من توفير البطارية.
- الجدولة غير دقيقة (inexact) عمدًا لتفادي إذن المنبهات الدقيقة، وقد يتأخر الإشعار بضع دقائق.
- في iOS يُطلب إذن الإشعارات عند اختيار الخطة.
- هذا التطبيق أداة مساعدة، وإن كانت العادة تؤثر على حياتك بشدة فاستشارة مختص نفسي مفيدة.
