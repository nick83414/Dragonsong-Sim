package main

import (
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
)

func TestRejectShortArchive(t *testing.T) {
	if stage(t.TempDir(), strings.NewReader("bad"), patch) == nil {
		t.Fatal("accepted truncated archive")
	}
}
func TestPortable(t *testing.T) {
	base := os.Getenv("DSR_ARCHIVE")
	if base == "" {
		t.Skip("set DSR_ARCHIVE to the v1.1 ZIP")
	}
	f, err := os.Open(base)
	if err != nil {
		t.Fatal(err)
	}
	defer f.Close()
	dir := t.TempDir()
	tmp := t.TempDir()
	if err = stage(tmp, f, patch); err != nil {
		t.Fatal(err)
	}
	engine := filepath.Join(tmp, "DSR-TW-Setup.exe")
	if err = verify(engine, engineHash); err != nil {
		t.Fatal(err)
	}
	// Exercise the same Godot pack under the native test host.
	bin, err := exec.LookPath("godot")
	if err != nil {
		t.Fatal(err)
	}
	native, err := os.ReadFile(bin)
	if err != nil {
		t.Fatal(err)
	}
	setup := filepath.Join(tmp, "DSR-TW-Setup")
	if err = os.WriteFile(setup, native, 0700); err != nil {
		t.Fatal(err)
	}
	launch := func(file string) string {
		cmd := exec.Command(file, "--headless", "--quit-after", "15")
		cmd.Dir = filepath.Dir(file)
		out, err := cmd.CombinedOutput()
		if err != nil || strings.Contains(string(out), "ERROR:") {
			t.Fatalf("%v %s", err, out)
		}
		return string(out)
	}
	launch(setup)
	final := bundled.path(dir)
	if err = publish(tmp, final, bundled); err != nil {
		t.Fatal(err)
	}
	if err = verify(filepath.Join(final, game), engineHash); err != nil {
		t.Fatal(err)
	}
	if err = verify(filepath.Join(final, data), packHash); err != nil {
		t.Fatal(err)
	}
	isolated := t.TempDir()
	if err = os.Link(filepath.Join(final, data), filepath.Join(isolated, data)); err != nil {
		t.Fatal(err)
	}
	executable := filepath.Join(isolated, game)
	if err = os.WriteFile(executable, native, 0700); err != nil {
		t.Fatal(err)
	}
	out := launch(executable)
	t.Log(out)
	if !strings.Contains(out, "TW P3LimitCutMain") {
		t.Fatal("no localized scene")
	}
}

func TestStableFolder(t *testing.T) {
	dir := t.TempDir()
	folder := bundled.path(dir)
	next := release{Version: "8.3", PackSHA256: "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"}
	if next.path(dir) != folder || filepath.Base(folder) != "DSR-TW" {
		t.Fatal(folder)
	}
	pending := filepath.Join(folder, ".pending")
	must := func(err error) {
		if err != nil {
			t.Fatal(err)
		}
	}
	must(os.MkdirAll(pending, 0700))
	write := func(name, content string) { must(os.WriteFile(name, []byte(content), 0600)) }
	write(filepath.Join(folder, data), "old")
	write(filepath.Join(folder, "custom"), "keep")
	write(filepath.Join(folder, "installed.json"), "old")
	write(filepath.Join(pending, "installed.json"), `{"Version":"8.3","PackSHA256":"`+next.PackSHA256+`"}`)
	write(filepath.Join(pending, data), "damaged")
	if activate(folder) == nil {
		t.Fatal("accepted damaged package")
	}
	if b, _ := os.ReadFile(filepath.Join(folder, data)); string(b) != "old" {
		t.Fatal("lost old pack")
	}
	write(filepath.Join(pending, data), "")
	must(activate(folder))
	must(activate(folder))
	got, err := readReceipt(folder)
	must(err)
	if got.Version != next.Version {
		t.Fatal(got)
	}
	if b, _ := os.ReadFile(filepath.Join(folder, "custom")); string(b) != "keep" {
		t.Fatal("lost custom file")
	}
	if _, err = os.Stat(pending); !os.IsNotExist(err) {
		t.Fatal("pending left behind")
	}
}
