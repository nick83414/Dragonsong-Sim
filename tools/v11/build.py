from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
from io import BytesIO
import sys
import json
from net_hooks import adapters

here = Path(__file__).resolve().parent
sys.path.insert(0, str(here.parent / 'windows'))
from pck import write_pck

out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
with ZipFile(BytesIO(), 'w') as stage:
    stage.writestr('.godot/global_script_class_cache.cfg', 'list=[]\n')
    stage.writestr('project.godot', 'config_version=5\n[application]\nconfig/name="DSR TW Setup"\nrun/main_scene="res://install.tscn"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
    stage.writestr('install.tscn', '''[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://install.gd" id="1"]
[node name="Installer" type="Node"]
script = ExtResource("1")
''')
    extra = dict(adapters())
    for key, code in extra.items():
        stage.writestr('tw/' + key + '.gd',code)
    installer = (here / 'install.gd').read_text().replace('const MODS = [', 'const MODS = [' + json.dumps(list(extra))[1:-1] + ',')
    stage.writestr('install.gd',installer)
    stage.write(here / "DSR_P2a_Arena.png", "tw/DSR_P2a_Arena.png")
    for name in ['pad', 'updater', 'room', 'world', 'drill', 'overlay', 'first', 'second', 'flames', 'tuufless', 'mechanics_zh_tw']:
        src = here.parent.parent / 'scripts' if name in ('tuufless', 'mechanics_zh_tw') else here
        stage.write(src / (name + '.gd'), 'tw/' + name + '.gd')
    write_pck(stage, out / 'DSR-TW-Setup.pck')
with ZipFile(out / 'DSR-ZH-Windows.zip', 'w', ZIP_DEFLATED) as release:
    release.write(out / 'DSR-TW-Setup.pck', 'DSR-TW-Setup.pck')
    for path in ['Install-TW.bat','Readme-ZH.txt']:
        release.writestr(path, (here / path).read_text().replace('\n','\r\n').encode('ascii' if path.endswith('.bat') else 'utf-8-sig'))
    release.write(here.parent.parent / 'LICENSE', 'LICENSE')
