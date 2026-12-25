// Build with the V4 installer pack from tools/v11/build.py in this directory.
package main

import (
	"archive/zip"
	"bufio"
	"crypto/sha256"
	_ "embed"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"time"
)

//go:embed DSR-TW-Setup.pck
var patch []byte

const url = "https://github.com/WCGH/Dragonsong-Sim/releases/download/v1.1/dsr-sim-1.1.0.zip"
const backupURL = "https://github.com/nick83414/Dragonsong-Sim/releases/download/upstream-v1.1/dsr-sim-1.1.0.zip"
const size = 315639296
const digest = "f0ee6b926bc81ecf20b0a4036900bb52536e7ea000f9f6dbde124b89e942c45f"
const engineHash = "967d9f53526b1e61f78e3cf6e496433c5b7704db6de3cf8d70b53a3d0d6a2bef"
const packHash = "f3818a9664931c493efaa0f67a95e75a787ef3ac855f729d280018d936f25d05"
const game = "dsr-sim-TW.exe"
const data = "dsr-sim-TW.pck"

func main() {
	if len(os.Args) > 1 && os.Args[1] == "--apply" {
		self, err := os.Executable()
		if err != nil || len(os.Args) != 4 {
			os.Exit(2)
		}
		if err = apply(filepath.Dir(self), os.Args[2], os.Args[3]); err != nil {
			fmt.Println(err)
			os.Exit(1)
		}
		return
	}
	if err := run(); err != nil {
		fmt.Println("\n無法啟動 / Launch failed:", err)
		fmt.Println("按 Enter 關閉 / Press Enter to close.")
		bufio.NewReader(os.Stdin).ReadString('\n')
		os.Exit(1)
	}
}

func run() error {
	self, err := os.Executable()
	if err != nil {
		return err
	}
	dir := filepath.Dir(self)
	final := bundled.path(dir)
	r := bundled
	info, statErr := os.Lstat(final)
	if statErr == nil {
		if !info.IsDir() {
			return fmt.Errorf("invalid DSR-TW directory")
		}
		if _, err = readReceipt(final); err != nil {
			return fmt.Errorf("DSR-TW 已存在，無法辨識安裝資訊，請先移走該資料夾")
		}
		if err = activate(final); err != nil {
			return err
		}
		r, err = readReceipt(final)
		if err != nil {
			return err
		}
	} else if !os.IsNotExist(statErr) {
		return statErr
	}
	if os.IsNotExist(statErr) || rank(r.Version) < rank(version) {
		if err = prepare(dir, bundled, patch); err != nil {
			return err
		}
		if err = activate(final); err != nil {
			return err
		}
		r = bundled
	}
	if err := r.check(dir); err != nil {
		return fmt.Errorf("請移走 %s 資料夾再重試：%w", filepath.Base(final), err)
	}
	fmt.Println("正在啟動 V" + r.Version)
	cmd := exec.Command(filepath.Join(final, game))
	cmd.Dir = final
	cmd.Env = append(os.Environ(), "DSR_TW_LAUNCHER="+self)
	return cmd.Start()
}

func apply(dir, approved, hash string) error {
	if rank(approved) <= rank(version) || !validHash.MatchString(hash) {
		return fmt.Errorf("invalid update")
	}
	// Recheck GitHub independently. Never trust a local patch or caller-supplied digest alone.
	b, err := fetch("latest.json", 16384, 12*time.Second)
	if err != nil {
		return err
	}
	r, err := parseRelease(b)
	if err != nil || r.Version != approved || r.ZipSHA256 != hash {
		return fmt.Errorf("release changed")
	}
	if r.check(dir) == nil {
		return nil
	}
	file, err := os.Open(filepath.Join(dir, ".dsr-"+hash+".zip"))
	if err != nil {
		return err
	}
	defer file.Close()
	buf, err := io.ReadAll(io.LimitReader(file, r.Bytes+1))
	if err != nil {
		return err
	}
	payload, err := unpack(r, buf)
	if err != nil {
		return err
	}
	return prepare(dir, r, payload)
}

func prepare(dir string, r release, payload []byte) error {
	tmp, err := os.MkdirTemp(dir, ".dsr-tw-")
	if err != nil {
		return err
	}
	defer os.RemoveAll(tmp)
	if err = stageBase(dir, tmp, payload); err != nil {
		return err
	}
	fmt.Println("正在建立獨立繁中版 / Preparing local copy...")
	cmd := exec.Command(filepath.Join(tmp, "DSR-TW-Setup.exe"), "--headless")
	cmd.Dir = tmp
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	if err = cmd.Run(); err != nil {
		return err
	}
	return publish(tmp, r.path(dir), r)
}

func stageBase(dir, tmp string, payload []byte) error {
	cached := filepath.Join(dir, cache)
	if f, err := os.Open(cached); err == nil {
		err = stage(tmp, f, payload)
		f.Close()
		if err == nil {
			return nil
		}
		if verify(cached, digest) == nil {
			return err
		}
	}
	client := http.Client{Timeout: 10 * time.Minute, Transport: &http.Transport{Proxy: http.ProxyFromEnvironment, ResponseHeaderTimeout: 20 * time.Second, TLSHandshakeTimeout: 10 * time.Second}, CheckRedirect: func(req *http.Request, via []*http.Request) error {
		if req.URL.Scheme != "https" || len(via) > 8 {
			return fmt.Errorf("invalid redirect")
		}
		return nil
	}}
	if err := trySources(&client, []string{url, backupURL}, func(body io.Reader) error { return receive(tmp, body) }); err != nil {
		return err
	}
	if err := extract(tmp, payload); err != nil {
		return err
	}
	if err := os.Rename(filepath.Join(tmp, "v1.1.zip"), cached); err != nil {
		fmt.Println("無法保留原版快取", err)
	}
	return nil
}

func trySources(client *http.Client, sources []string, receive func(io.Reader) error) error {
	var last error
	for i, src := range sources {
		if i == 0 {
			fmt.Println("從原作者下載 v1.1 (301 MiB)")
		} else {
			fmt.Println("原始來源失敗，改用 GitHub 備援", last)
		}
		res, err := client.Get(src)
		if err != nil {
			last = err
			continue
		}
		if res.StatusCode != http.StatusOK {
			err = fmt.Errorf("GitHub HTTP %d", res.StatusCode)
		} else {
			err = receive(res.Body)
		}
		res.Body.Close()
		if err == nil {
			return nil
		}
		last = err
	}
	return fmt.Errorf("無法下載已驗證的 v1.1：%w", last)
}

func verify(path, want string) error {
	f, err := os.Open(path)
	if err != nil {
		return err
	}
	defer f.Close()
	h := sha256.New()
	if _, err = io.Copy(h, f); err != nil {
		return err
	}
	if fmt.Sprintf("%x", h.Sum(nil)) != want {
		return fmt.Errorf("SHA-256 mismatch: %s", filepath.Base(path))
	}
	return nil
}

func stage(tmp string, body io.Reader, payload []byte) error {
	if err := receive(tmp, body); err != nil {
		return err
	}
	return extract(tmp, payload)
}
func receive(tmp string, body io.Reader) error {
	path := filepath.Join(tmp, "v1.1.zip")
	out, err := os.Create(path)
	if err != nil {
		return err
	}
	n, err := io.Copy(out, io.LimitReader(body, size+1))
	closeErr := out.Close()
	if err != nil {
		return err
	}
	if closeErr != nil {
		return closeErr
	}
	if n != size {
		return fmt.Errorf("incomplete or unexpected download (%d bytes)", n)
	}
	if err = verify(path, digest); err != nil {
		return err
	}
	fmt.Println("下載驗證成功 / Download verified.")
	return nil
}
func extract(tmp string, payload []byte) error {
	archive, err := zip.OpenReader(filepath.Join(tmp, "v1.1.zip"))
	if err != nil {
		return err
	}
	defer archive.Close()
	for src, dst := range map[string]string{"dsr-sim.exe": "DSR-TW-Setup.exe", "dsr-sim.pck": "dsr-sim.pck"} {
		f, err := archive.Open(src)
		if err != nil {
			return err
		}
		dest, err := os.OpenFile(filepath.Join(tmp, dst), os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0700)
		if err != nil {
			f.Close()
			return err
		}
		_, err = io.Copy(dest, f)
		f.Close()
		closeErr := dest.Close()
		if err != nil {
			return err
		}
		if closeErr != nil {
			return closeErr
		}
	}
	return os.WriteFile(filepath.Join(tmp, "DSR-TW-Setup.pck"), payload, 0600)
}

func publish(tmp, final string, r release) error {
	ready := filepath.Join(tmp, "ready")
	if err := os.Mkdir(ready, 0700); err != nil {
		return err
	}
	for src, dst := range map[string]string{"DSR-TW-Setup.exe": game, data: data} {
		if err := os.Rename(filepath.Join(tmp, src), filepath.Join(ready, dst)); err != nil {
			return err
		}
	}
	if err := verify(filepath.Join(ready, data), r.PackSHA256); err != nil {
		return err
	}
	if err := verify(filepath.Join(ready, game), engineHash); err != nil {
		return err
	}
	receipt, err := json.Marshal(r)
	if err != nil {
		return err
	}
	if err = os.WriteFile(filepath.Join(ready, "installed.json"), receipt, 0600); err != nil {
		return err
	}
	if _, err = os.Lstat(final); os.IsNotExist(err) {
		return os.Rename(ready, final)
	}
	old, err := readReceipt(final)
	if err != nil {
		return err
	}
	if rank(old.Version) >= rank(r.Version) {
		return fmt.Errorf("not a newer version")
	}
	if err = verify(filepath.Join(final, game), engineHash); err != nil {
		return err
	}
	if err = os.Remove(filepath.Join(ready, game)); err != nil {
		return err
	}
	return os.Rename(ready, filepath.Join(final, ".pending"))
}
