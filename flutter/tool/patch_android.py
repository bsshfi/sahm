"""يضبط مشروع الأندرويد اللي يولّده `flutter create` (يشتغل في GitHub Actions).
- الاسم: سهم | SAHM — بالطول فقط — الصلاحيات (إنترنت، الموقع، الاهتزاز)
- مفتاح التوقيع التجريبي الثابت عشان التحديث يتثبّت فوق القديم، ومفتاح الرفع لنسخة Google Play"""
import os, re, shutil
T = os.path.dirname(__file__)
A = os.path.join(T, '..', 'android')
man = os.path.join(A, 'app', 'src', 'main', 'AndroidManifest.xml')
s = open(man, encoding='utf-8').read()
s = re.sub(r'android:label="[^"]*"', 'android:label="سهم | SAHM"', s, count=1)
for perm in ['android.permission.INTERNET', 'android.permission.ACCESS_FINE_LOCATION', 'android.permission.ACCESS_COARSE_LOCATION', 'android.permission.VIBRATE', 'android.permission.WAKE_LOCK']:
    if perm not in s:
        s = s.replace('<application', f'<uses-permission android:name="{perm}"/>\n    <application', 1)
if 'screenOrientation' not in s:
    s = s.replace('android:name=".MainActivity"', 'android:name=".MainActivity"\n            android:screenOrientation="portrait"', 1)
if 'xmlns:tools' not in s:
    s = s.replace('<manifest ', '<manifest xmlns:tools="http://schemas.android.com/tools" ', 1)
if 'permission.AD_ID' not in s:
    s = s.replace('<application', '<uses-permission android:name="com.google.android.gms.permission.AD_ID" tools:node="remove"/>\n    <application', 1)
# روابط البريد والمتصفح (Android 11+)
if '<queries>' in s and 'mailto' not in s:
    s = s.replace('<queries>', '<queries>\n        <intent><action android:name="android.intent.action.SENDTO"/><data android:scheme="mailto"/></intent>\n        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>\n        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="market"/></intent>', 1)
# روابط سهم (https://sahm.wamdarc.com/#lat,lon~name) تفتح في التطبيق، ويستقبلها app_links بدل موجّه Flutter
if 'sahm.wamdarc.com' not in s:
    s = s.replace('</activity>', '''    <meta-data android:name="flutter_deeplinking_enabled" android:value="false"/>
            <intent-filter android:autoVerify="true">
                <action android:name="android.intent.action.VIEW"/>
                <category android:name="android.intent.category.DEFAULT"/>
                <category android:name="android.intent.category.BROWSABLE"/>
                <data android:scheme="https" android:host="sahm.wamdarc.com"/>
            </intent-filter>
        </activity>''', 1)
open(man, 'w', encoding='utf-8').write(s)

shutil.copy(os.path.join(T, 'sahm-test.keystore'), os.path.join(A, 'app', 'sahm-test.keystore'))
g = os.path.join(A, 'app', 'build.gradle.kts')
t = open(g, encoding='utf-8').read()
if 'sahm-test.keystore' not in t:
    t = t.replace('    buildTypes {', '''    signingConfigs {
        create("upload") {
            storeFile = file("upload.jks")
            storePassword = System.getenv("SAHM_KEYSTORE_PASSWORD") ?: ""
            keyAlias = System.getenv("SAHM_KEY_ALIAS") ?: ""
            keyPassword = System.getenv("SAHM_KEY_PASSWORD") ?: ""
        }
        create("sahm") {
            storeFile = file("sahm-test.keystore")
            storePassword = "android"
            keyAlias = "androiddebugkey"
            keyPassword = "android"
        }
    }

    buildTypes {''', 1)
    t = t.replace('signingConfig = signingConfigs.getByName("debug")', 'signingConfig = if (System.getenv("SAHM_PLAY") == "1") signingConfigs.getByName("upload") else signingConfigs.getByName("sahm")')
t = re.sub(r'minSdk\s*=\s*flutter\.minSdkVersion', 'minSdk = 23', t)
open(g, 'w', encoding='utf-8').write(t)
if 'sahm-test.keystore' not in t or 'SAHM_PLAY' not in t:
    raise SystemExit('✗ gradle patch failed')
print('✓ android patched')
