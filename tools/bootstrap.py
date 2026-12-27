"""Generate standard Flutter platform runners while preserving the supplied Dart source."""
from pathlib import Path
import shutil, subprocess, sys, tempfile, re
root = Path(__file__).resolve().parent.parent
flutter = shutil.which('flutter')
if not flutter:
    sys.exit('Install Flutter and add flutter/bin to PATH first.')
if (root/'android').exists() or (root/'ios').exists():
    sys.exit('Platform folders already exist. Refusing to overwrite them. Move them aside to regenerate.')
with tempfile.TemporaryDirectory() as temp:
    scaffold=Path(temp)/'lifevault'
    subprocess.run([flutter,'create','--no-pub','--org','com.lifevault','--project-name','lifevault','--platforms=android,ios',str(scaffold)],check=True,shell=sys.platform=='win32')
    for name in ('android','ios','.metadata'):
        src=scaffold/name
        if src.is_dir(): shutil.copytree(src,root/name)
        elif src.exists(): shutil.copy2(src,root/name)
manifest=root/'android/app/src/main/AndroidManifest.xml'
s=manifest.read_text(encoding='utf-8').replace('android:label="lifevault"','android:label="LifeVault"')
s=s.replace('<application','''<uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.CAMERA" />
    <uses-permission android:name="android.permission.RECORD_AUDIO" />
    <uses-permission android:name="android.permission.USE_BIOMETRIC" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
    <application android:allowBackup="false"''',1)
s=s.replace('</application>','''    <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON" />
            </intent-filter>
        </receiver>
    </application>''')
manifest.write_text(s,encoding='utf-8')
activity=next((root/'android/app/src/main').rglob('MainActivity.kt'))
s=activity.read_text(encoding='utf-8').replace('io.flutter.embedding.android.FlutterActivity','io.flutter.embedding.android.FlutterFragmentActivity').replace(': FlutterActivity()',': FlutterFragmentActivity()')
activity.write_text(s,encoding='utf-8')
# Local authentication requires an AppCompat theme on older Android versions.
for styles in (root/'android/app/src/main/res').glob('values*/styles.xml'):
    s=styles.read_text(encoding='utf-8'); s=re.sub(r'(<style name="LaunchTheme" parent=")[^"]+',r'\g<1>Theme.AppCompat.DayNight.NoActionBar',s);styles.write_text(s,encoding='utf-8')
gradle=root/'android/app/build.gradle.kts'
if not gradle.exists(): raise RuntimeError('Expected a recent Flutter SDK with Kotlin Gradle templates.')
s=gradle.read_text(encoding='utf-8');s=re.sub(r'minSdk\s*=\s*flutter.minSdkVersion','minSdk = 23',s);s=re.sub(r'compileSdk\s*=\s*flutter.compileSdkVersion','compileSdk = maxOf(flutter.compileSdkVersion, 35)',s)
s=s.replace('compileOptions {','compileOptions {\n        isCoreLibraryDesugaringEnabled = true',1)
s+='\n dependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n';gradle.write_text(s,encoding='utf-8')
plist=root/'ios/Runner/Info.plist'
s=plist.read_text(encoding='utf-8');i=s.rfind('</dict>');s=s[:i]+'''<key>NSCameraUsageDescription</key><string>Scan documents and codes, and capture memories.</string>
    <key>NSPhotoLibraryUsageDescription</key><string>Attach photos to your vault.</string>
    <key>NSMicrophoneUsageDescription</key><string>Record voice notes and videos.</string>
    <key>NSFaceIDUsageDescription</key><string>Unlock your personal vault.</string>
    '''+s[i:];plist.write_text(s,encoding='utf-8')
for proj in (root/'ios').rglob('project.pbxproj'):
    s=proj.read_text(encoding='utf-8');s=re.sub(r'IPHONEOS_DEPLOYMENT_TARGET = [\d.]+;', 'IPHONEOS_DEPLOYMENT_TARGET = 15.5;',s);proj.write_text(s,encoding='utf-8')
# ML Kit needs iOS 15.5. Current Flutter may generate its Podfile on first run; README covers it.
print('Platform runners generated. Run flutter pub get, then flutter analyze and flutter run.')
