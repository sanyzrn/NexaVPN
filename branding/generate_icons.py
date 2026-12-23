"""Derive preview launcher and tray assets from the owner's NexVPN mark."""
from pathlib import Path
import base64, io, re
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[1]
# Rename all localized app titles before slang generates the Dart strings.
for p in (root/'assets/translations').glob('*.i18n.json'):
    text=p.read_text(encoding='utf-8')
    localized=re.sub(r'("appTitle"\s*:\s*)"[^"]*"',r'\1"NexaVPN"',text,count=1)
    if localized!=text: p.write_text(localized,encoding='utf-8')
source = Image.open(io.BytesIO(base64.b64decode((root / 'branding/icon.png.b64').read_text()))).convert('RGBA')
res = root / 'android/app/src/main/res'
for density, size in {'mdpi':48,'hdpi':72,'xhdpi':96,'xxhdpi':144,'xxxhdpi':192}.items():
    for suffix in ('','_round'):
        source.resize((size,size),Image.Resampling.LANCZOS).save(res / f'mipmap-{density}/ic_launcher{suffix}.webp', lossless=True)
# Adaptive icon: centered mark already has safe padding; use distinct background for OS masking.
(res/'drawable-nodpi').mkdir(exist_ok=True)
source.resize((432,432),Image.Resampling.LANCZOS).save(res/'drawable-nodpi/nexa_launcher_mark.png')
(res/'drawable/ic_launcher_foreground.xml').write_text('''<?xml version="1.0" encoding="utf-8"?>\n<bitmap xmlns:android="http://schemas.android.com/apk/res/android" android:src="@drawable/nexa_launcher_mark" android:gravity="fill"/>\n''')
(res/'values/ic_launcher_background.xml').write_text('''<?xml version="1.0" encoding="utf-8"?>\n<resources><color name="ic_launcher_background">#000000</color></resources>\n''')
banner = Image.new('RGBA',(320,180),'#000000')
logo=source.resize((180,180),Image.Resampling.LANCZOS)
banner.alpha_composite(logo,(70,0));banner.save(res/'mipmap-xhdpi/ic_banner.png')
res_banner=res/'drawable-nodpi/nexa_banner_mark.png';banner.resize((640,360),Image.Resampling.LANCZOS).save(res_banner)
(res/'drawable/ic_banner_foreground.xml').write_text('<bitmap xmlns:android="http://schemas.android.com/apk/res/android" android:src="@drawable/nexa_banner_mark" android:gravity="fill"/>\n')
(res/'values/ic_banner_background.xml').write_text('<resources><color name="ic_banner_background">#000000</color></resources>\n')
source.save(root/'windows/runner/resources/app_icon.ico',sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)])
for p in (root/'assets/images').glob('tray_icon*'):
    if p.suffix not in {'.png','.ico'}: continue
    if p.suffix=='.ico':
        size=Image.open(p).size[0]
    else:
        size=Image.open(p).size[0]
    img=source.resize((size,size),Image.Resampling.LANCZOS)
    if 'connected' in p.stem and 'disconnected' not in p.stem:
        d=ImageDraw.Draw(img);r=max(2,size//8);d.ellipse((size-2*r-1,size-2*r-1,size-1,size-1),fill='#36d58c',outline='#101010',width=max(1,size//32))
    if p.suffix=='.ico': img.save(p,sizes=[(size,size)])
    else: img.save(p)
