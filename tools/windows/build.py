"""Run with Python 3 from the project root. No original PCK required."""
from pathlib import Path
import json
import re
import sys
import zipfile
import tempfile
from pck import write_pck

out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
root = Path(__file__).parent
menu = Path('scenes/encounters/dsr/main_menu.tscn')
classes = []
with tempfile.TemporaryFile() as stage, zipfile.ZipFile(stage, 'w') as pack:
    project = Path('project.godot').read_text()
    project = project.replace('res://' + str(menu.as_posix()), 'res://boot.tscn')
    project = project.replace('res://scripts/', 'res://tw/scripts/')
    project = project.replace('custom_user_dir_name="DSR Sim"', 'custom_user_dir_name="DSR Sim zh-TW"')
    project = re.sub(r'^(boot_splash/|config/icon=).*\n', '', project, flags=re.M)
    pack.writestr('project.godot', project)
    pack.write(root / 'boot.gd', 'boot.gd')
    pack.writestr('boot.tscn', '''[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://boot.gd" id="1"]
[node name="Boot" type="Node"]
script = ExtResource("1")
''')
    assets = re.findall(r'path="(res://assets/[^"]+)"', menu.read_text())
    pack.writestr('tw/menu_assets.txt', '\n'.join(assets))
    # Namespace source resources to avoid exported .remap entries in the base pack.
    for folder in ['scripts', 'scenes']:
        for path in sorted(Path(folder).rglob('*')):
            if path.suffix not in ('.tscn', '.gd', '.tres'):
                continue
            text = path.read_text(encoding='utf8')
            text = re.sub(r'res://(?=(scripts|scenes)/)', 'res://tw/', text)
            if path.suffix == '.gd':
                name = re.search(r'^class_name (\w+)', text, re.M)
                if name:
                    base = re.search(r'^extends (\w+)', text, re.M)[1]
                    classes.append({'class': name[1], 'base': base, 'icon': '',
                                    'is_abstract': False, 'is_tool': False, 'language': 'GDScript', 'path': 'res://tw/' + path.as_posix()})
            else:
                text = re.sub(r' uid="uid://[^"]+"', '', text)
            pack.writestr('tw/' + path.as_posix(), text)
    # The exported boss scene refers to its original script path.
    boss = 'scenes/encounters/dsr/phase_7/enemies/dragonking.gd'
    pack.writestr(boss + '.remap', f'[remap]\npath="res://tw/{boss}"\n')
    pack.writestr('.godot/global_script_class_cache.cfg', 'list=' + json.dumps(classes))
    pack.write('LICENSE')
    pack.write('README.md')
    print(len(classes), 'classes,', len(assets), 'menu resources')

    write_pck(pack, out / 'dsr-zh-v3.pck')

with zipfile.ZipFile(out / 'DSR-ZH-Windows.zip', 'w', zipfile.ZIP_DEFLATED) as release:
    release.write(out / 'dsr-zh-v3.pck', 'dsr-zh-v3.pck')
    for name in ('Start-ZH.bat', 'Get-Assets.bat', 'Readme-ZH.txt'):
        data = (root / name).read_text(encoding='utf8').replace('\n', '\r\n')
        release.writestr(name, data.encode('ascii' if name.endswith('.bat') else 'utf-8-sig'))
