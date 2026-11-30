#!/usr/bin/env python3
"""Smoke-test a local-auth debug APK against a throwaway local Minder server.

Build for android-x64 with LOCAL_AUTH=true and API_BASE=http://10.0.2.2:8797,
install in a disposable emulator, and start an empty development server on 8797.
MINDER_ADB, MINDER_ANDROID_SERIAL and MINDER_URL override the local defaults.
Never use this check with a production database or a physical phone.
"""
import json,os,re,shlex,subprocess,time,urllib.request,xml.etree.ElementTree as ET
from pathlib import Path
serial=os.environ.get('MINDER_ANDROID_SERIAL','emulator-5586')
if not serial.startswith('emulator-'): raise SystemExit('Use a disposable emulator, not a physical phone.')
prefix=shlex.split(os.environ.get('MINDER_ADB','podman exec minder-board-emulator adb'))+['-s',serial]
base=os.environ.get('MINDER_URL','http://127.0.0.1:8797')
def adb(*args):return subprocess.check_output(prefix+list(args),text=True)
def tree():
 for _ in range(10):
  adb('shell','rm','-f','/sdcard/board.xml')
  result=adb('shell','uiautomator','dump','/sdcard/board.xml')
  if 'dumped' in result:
   return ET.fromstring(adb('shell','cat','/sdcard/board.xml'))
  time.sleep(.5)
 raise AssertionError('Android accessibility tree did not settle')
def nodes():return list(tree().iter('node'))
def tap(label):
 for _ in range(8):
  for n in nodes():
   if label in (n.get('text'),n.get('content-desc')):
    a,b,c,d=map(int,re.findall(r'\d+',n.get('bounds')))
    adb('shell','input','tap',str((a+c)//2),str((b+d)//2));return
  time.sleep(.5)
 raise AssertionError('No control '+label)
def board():return json.load(urllib.request.urlopen(base+'/v1/board'))
def wait_column(column,title):
 for _ in range(30):
  if any(i['title']==title for i in board()[column]):return
  time.sleep(.2)
 raise AssertionError((column,board()))
assert all(not items for items in board().values()), 'Start with an empty throwaway database'
adb('shell','settings','put','secure','accessibility_enabled','1')
adb('shell','am','start','-n','io.liveleds.minder/.MainActivity')
tap('Board')
# Interact with the native keyboard and composer.
for n in nodes():
 if n.get('class')=='android.widget.EditText':
  a,b,c,d=map(int,re.findall(r'\d+',n.get('bounds')))
  adb('shell','input','tap',str((a+c)//2),str((b+d)//2));break
else:raise AssertionError('No add field')
# Wait for actual focus; startup and the keyboard can briefly remove the tree.
for _ in range(8):
 fields=[n for n in nodes() if n.get('class')=='android.widget.EditText']
 if fields and fields[0].get('focused')=='true':break
 time.sleep(.5)
else:raise AssertionError('Add field never received focus')
adb('shell','input','text','Native%ssmoke%stask')
for _ in range(8):
 if any(n.get('text')=='Native smoke task' for n in nodes()):break
 time.sleep(.5)
else:raise AssertionError('Native typing never reached the composer')
adb('shell','input','keyevent','66')
wait_column('open','Native smoke task')
adb('shell','input','keyevent','4')
tap('Start');wait_column('in_progress','Native smoke task')
tap('Undo');wait_column('open','Native smoke task')
tap('Start');wait_column('in_progress','Native smoke task')
tap('In progress, 1');tap('Done');wait_column('done','Native smoke task')
tap('Done, 1');tap('Reopen');wait_column('open','Native smoke task')
# Native pause/resume must refresh a board changed while sleeping.
adb('shell','input','keyevent','3')
req=urllib.request.Request(base+'/v1/items',data=json.dumps({'title':'Added while asleep'}).encode(),headers={'Content-Type':'application/json'})
with urllib.request.urlopen(req) as response:assert response.status==201
adb('shell','am','start','-n','io.liveleds.minder/.MainActivity')
tap('To pick up, 2')
labels=[n.get('text') or n.get('content-desc') for n in nodes()]
assert any('Added while asleep' in label for label in labels if label),labels
# Leaving must clear Undo; returning must not repeat it.
tap('Calendar');tap('Board')
assert 'Undo' not in [n.get('text') or n.get('content-desc') for n in nodes()]
adb('shell','screencap','-p','/sdcard/board-native.png')
Path('docs/evidence/native-board.png').write_bytes(subprocess.check_output(prefix+['exec-out','cat','/sdcard/board-native.png']))
print('PASS: native keyboard add, Start, Undo, Done, Reopen, background mutation/resume refresh, Calendar/Board navigation and no repeated Undo.')
