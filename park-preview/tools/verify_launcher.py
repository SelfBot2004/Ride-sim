#!/usr/bin/env python3
"""Check actual signed APK active launcher resources; not a physical launcher screenshot."""
from pathlib import Path
import argparse,hashlib,io,json,math,re,subprocess,zipfile
from PIL import Image, ImageChops
p=argparse.ArgumentParser();p.add_argument('apk',type=Path);p.add_argument('--aapt2',required=True,type=Path);p.add_argument('--json',type=Path);a=p.parse_args()
base=Path(__file__).resolve().parent
def src(n):return Image.open(base/"assets"/n).convert("RGBA")
checks=[];errors=[]
def ck(v,desc): (checks if v else errors).append(desc)
def run(*args):
 x=subprocess.run([str(a.aapt2),*args,str(a.apk)],capture_output=True,text=True)
 ck(x.returncode==0,'aapt2 '+str(args))
 return x.stdout+x.stderr
with zipfile.ZipFile(a.apk) as z:
 names=set(z.namelist())
 manifest=run('dump','xmltree','--file','AndroidManifest.xml')
 xml=run('dump','xmltree','--file','res/mipmap-anydpi-v26/icon.xml')
 resources=run('dump','resources')
 icid=re.search(r'android:icon\(0x[0-9a-f]+\)=@(0x[0-9a-f]+)',manifest)
 ck(icid is not None and re.search(r'resource '+re.escape(icid[1])+r' mipmap/icon\b',resources) is not None,'manifest icon references active mipmap/icon')
 ck(all(('E: '+s+' ') in xml for s in ('adaptive-icon','background','foreground','monochrome')),'active adaptive icon XML has all three layers')
 for layer in ('icon_background','icon_foreground','icon_monochrome'):
  rid=re.search(r'resource (0x[0-9a-f]+) mipmap/'+layer+r'\b',resources)
  ck(rid is not None and ('=@'+rid[1]) in xml,'active XML references mapped '+layer)
 for den,reg,ad in [('xxxhdpi-v4',192,432),('xxhdpi-v4',144,324),('xhdpi-v4',96,216),('hdpi-v4',72,162),('mdpi-v4',48,108),('',192,432)]:
  prefix='res/mipmap'+('-'+den if den else '')+'/'
  layers={}
  for layer,expected in [('icon',reg),('icon_background',ad),('icon_foreground',ad),('icon_monochrome',ad)]:
   name=prefix+layer+'.webp';ck(name in names,'present '+name)
   if name not in names:continue
   im=Image.open(io.BytesIO(z.read(name))).convert('RGBA')
   ck(im.size==(expected,expected),'dimension '+name)
   layers[layer]=im
  if len(layers)!=4:continue
  bg,fg,mono=layers['icon_background'],layers['icon_foreground'],layers['icon_monochrome']
  ck(bg.getextrema()==((22,22),(56,56),(55,55),(255,255)),'solid original teal '+prefix)
  am,am2=fg.getchannel('A'),mono.getchannel('A')
  ck(am.getextrema()==am2.getextrema()==(0,255) and not ImageChops.difference(am,am2).getbbox(),'matching visible foreground/mono silhouette '+prefix)
  maxr=max(math.hypot(x+.5-ad/2,y+.5-ad/2) for y in range(ad) for x in range(ad) if am.getpixel((x,y))>0)
  ck(maxr<=ad*(132/432),'glyph remains inside Android safe radius '+prefix)
  if ad==432:
   ck(not ImageChops.difference(am,src('launcher_foreground.png').getchannel('A')).getbbox(),'exact source glyph alpha '+prefix)
   ck(not ImageChops.difference(am2,src('launcher_monochrome.png').getchannel('A')).getbbox(),'exact source monochrome alpha '+prefix)
 ck('res/drawable/splash_icon.webp' in names,'active splash present')
 inactive='res/mipmap-anydpi-v26/themed_icon.xml' not in names and 'themed_icon.xml' in resources
report={'pass':not errors,'checks':len(checks),'errors':errors,'inactive_themed_icon_table_warning_expected':inactive,'scope':'Actual APK launcher resources/active XML verified; physical launcher behavior not tested'}
if a.json:a.json.write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(report,indent=2));raise SystemExit(bool(errors))
