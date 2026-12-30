import pathlib, urllib.request

m = pathlib.Path('android/app/src/main/AndroidManifest.xml')
s = m.read_text()
perms = ''.join(
    f'    <uses-permission android:name="android.permission.{p}"/>\n'
    for p in ['INTERNET', 'WAKE_LOCK', 'FOREGROUND_SERVICE',
              'FOREGROUND_SERVICE_MEDIA_PLAYBACK'])
service = '''
        <service android:name="com.ryanheise.audioservice.AudioService"
            android:foregroundServiceType="mediaPlayback" android:exported="true">
            <intent-filter>
                <action android:name="android.media.browse.MediaBrowserService"/>
            </intent-filter>
        </service>
        <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MEDIA_BUTTON"/>
            </intent-filter>
        </receiver>
    </application>'''
for old, new in [
    ('    <application', perms + '    <application'),
    ('android:name=".MainActivity"',
     'android:name="com.ryanheise.audioservice.AudioServiceActivity"'),
    ('android:label="osaimi_library"', 'android:label="مكتبة العصيمي"'),
    ('    </application>', service),
]:
    assert old in s, old
    s = s.replace(old, new, 1)
m.write_text(s)

fonts = pathlib.Path('assets/fonts')
fonts.mkdir(parents=True, exist_ok=True)
base = 'https://raw.githubusercontent.com/google/fonts/main/ofl/amiri/'
for name in ['Amiri-Regular.ttf', 'Amiri-Bold.ttf']:
    urllib.request.urlretrieve(base + name, fonts / name)
with open('pubspec.yaml', 'a') as f:
    f.write('''  fonts:
    - family: Amiri
      fonts:
        - asset: assets/fonts/Amiri-Regular.ttf
        - asset: assets/fonts/Amiri-Bold.ttf
          weight: 700
''')
