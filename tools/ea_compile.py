# Compile check for Enemy Armor against the script set installed in your game folder.
# Usage: set CP2077_GAME_DIR to the game folder, then: python -I -X utf8 ea_compile.py
# Copies r6\scripts and the RED4ext plugin scripts into a temporary folder and runs redscript's
# compiler (engine\tools\scc.exe) there. It never writes into the game folder.
import os, shutil, subprocess, re, sys, tempfile

GAME = os.environ.get('CP2077_GAME_DIR')
if not GAME or not os.path.isdir(GAME):
    sys.exit('Set CP2077_GAME_DIR to the Cyberpunk 2077 game folder.')
TMP = os.path.join(tempfile.gettempdir(), 'cp77scc-ea')
if os.path.isdir(TMP):
    shutil.rmtree(TMP)
os.makedirs(TMP)
shutil.copy2(os.path.join(GAME, r'r6\cache\final.redscripts'), os.path.join(TMP, 'final.redscripts'))
shutil.copytree(os.path.join(GAME, r'r6\scripts'), os.path.join(TMP, 'scripts'))

plug = os.path.join(GAME, r'red4ext\plugins')
for d in sorted(os.listdir(plug)):
    s = os.path.join(plug, d, 'Scripts')
    if os.path.isdir(s):
        shutil.copytree(s, os.path.join(TMP, 'scripts', '_plugin_' + d), dirs_exist_ok=True)
    for f in ('module.reds', 'packed.reds'):
        if os.path.isfile(os.path.join(plug, d, f)):
            os.makedirs(os.path.join(TMP, 'scripts', '_plugin_' + d), exist_ok=True)
            shutil.copy2(os.path.join(plug, d, f), os.path.join(TMP, 'scripts', '_plugin_' + d, f))

scc = os.path.join(GAME, r'engine\tools\scc.exe')
r = subprocess.run([scc, '-compile', os.path.join(TMP, 'scripts'), '-customCacheDir', TMP],
                   capture_output=True, text=True, encoding='utf-8', errors='replace')
print('scc exit code', r.returncode)
log = os.path.join(TMP, 'logs', 'redscript_rCURRENT.log')
t = open(log, encoding='utf-8', errors='replace').read() if os.path.isfile(log) else (r.stdout + r.stderr)
errs = re.findall(r'^\[ERROR.*(?:\n(?!\[).*)*', t, flags=re.M)
warns = re.findall(r'^\[WARN.*(?:\n(?!\[).*)*', t, flags=re.M)
print('errors', len(errs), 'warnings', len(warns))
for e in errs[:30]:
    print('  ', e[:700])
for w in warns:
    if 'EnemyArmor' in w:
        print('  ', w[:500])
