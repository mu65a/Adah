"""Patches the generated Android project for flutter_local_notifications."""
import re
from pathlib import Path

root = Path("android/app")

# 1) AndroidManifest: permissions, receivers, app label
mf = root / "src/main/AndroidManifest.xml"
t = mf.read_text(encoding="utf-8")

perms = (
    '    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>\n'
    '    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>\n'
    '    <uses-permission android:name="android.permission.VIBRATE"/>\n'
)
if "POST_NOTIFICATIONS" not in t:
    t = t.replace("<application", perms + "    <application", 1)

receivers = """
        <receiver android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
"""
if "ScheduledNotificationReceiver" not in t:
    t = t.replace("</application>", receivers + "    </application>", 1)

t = re.sub(r'android:label="[^"]*"', 'android:label="عادة"', t, count=1)
mf.write_text(t, encoding="utf-8")

# 2) build.gradle(.kts): core library desugaring
for name in ("build.gradle.kts", "build.gradle"):
    g = root / name
    if not g.exists():
        continue
    s = g.read_text(encoding="utf-8")
    kts = name.endswith(".kts")
    if "isCoreLibraryDesugaringEnabled" not in s and "coreLibraryDesugaringEnabled" not in s:
        flag = ("isCoreLibraryDesugaringEnabled = true" if kts
                else "coreLibraryDesugaringEnabled true")
        s = s.replace("compileOptions {", "compileOptions {\n        " + flag, 1)
    dep = ('coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")' if kts
           else "coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'")
    if "desugar_jdk_libs" not in s:
        s += "\ndependencies {\n    " + dep + "\n}\n"
    g.write_text(s, encoding="utf-8")
    break
print("android patched")
