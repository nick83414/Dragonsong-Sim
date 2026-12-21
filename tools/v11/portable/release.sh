#!/usr/bin/env bash
set -eu
: "${DSR_ARCHIVE:?Set DSR_ARCHIVE to the official v1.1 ZIP}"
export DSR_ARCHIVE="$(realpath "$DSR_ARCHIVE")"
cd "$(dirname "$0")"
out=$(realpath -m "$1")
python3 -B ../build.py "$out"
cp main.go main_test.go update.go update_test.go notes.txt "$out/"
export LAUNCHER_HISTORY="$PWD/launcher-hashes.txt"
cd "$out"
export GO111MODULE=off CGO_ENABLED=0
go test -v -count=1 main.go update.go main_test.go update_test.go
GOOS=windows GOARCH=amd64 go build -trimpath -ldflags="-s -w" -o Play-DSR-TUUFLESS.exe main.go update.go
python3 - <<'PY'
import hashlib,json,re,pathlib,os
p=pathlib.Path
z=p("DSR-ZH-Windows.zip").read_bytes()
v=re.search(r'const version = "([0-9.]+)"',p("update.go").read_text())[1]
h=re.search(r'const packHash = "([a-f0-9]+)"',p("main.go").read_text())[1]
history=p(os.environ["LAUNCHER_HISTORY"])
hashes=history.read_text().splitlines()
current=hashlib.sha256(p("Play-DSR-TUUFLESS.exe").read_bytes()).hexdigest()
if current not in hashes:
    hashes.append(current)
    history.write_text("\n".join(hashes)+"\n")
p("latest.json").write_text(json.dumps(dict(Version=v,LauncherHashes=hashes,Notes=p("notes.txt").read_text().strip(),ZipSHA256=hashlib.sha256(z).hexdigest(),PackSHA256=h,Bytes=len(z)),ensure_ascii=False,indent=2))
PY
