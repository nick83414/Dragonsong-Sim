package main

import (
	"archive/zip"
	"bytes"
	"crypto/sha256"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"time"
)

const version = "8.14"
const feed = "https://raw.githubusercontent.com/nick83414/Dragonsong-Sim/zh-tw-download/"
const cache = "DSR-v1.1.zip"
const limit = 96 << 20

type release struct {
	Version    string
	Notes      string
	ZipSHA256  string
	PackSHA256 string
	Bytes      int64
}

var bundled = release{Version: version, PackSHA256: packHash}
var validVersion = regexp.MustCompile(`^[0-9]{1,4}\.[0-9]{1,4}(\.[0-9]{1,4})?$`)
var validHash = regexp.MustCompile(`^[a-f0-9]{64}$`)

func rank(v string) int64 {
	var parts [3]int64
	if !validVersion.MatchString(v) {
		return -1
	}
	for i, s := range strings.Split(v, ".") {
		parts[i], _ = strconv.ParseInt(s, 10, 64)
	}
	return parts[0]*100000000 + parts[1]*10000 + parts[2]
}
func parseRelease(b []byte) (release, error) {
	var r release
	if json.Unmarshal(b, &r) != nil || rank(r.Version) < 0 || !validHash.MatchString(r.ZipSHA256) || !validHash.MatchString(r.PackSHA256) || r.Bytes < 1 || r.Bytes > limit || len(r.Notes) > 2400 || strings.ContainsRune(r.Notes, 0) {
		return r, fmt.Errorf("版本資料格式錯誤")
	}
	return r, nil
}
func (r release) path(dir string) string { return filepath.Join(dir, "DSR-TW") }
func (r release) check(dir string) error {
	if err := verify(filepath.Join(r.path(dir), game), engineHash); err != nil {
		return err
	}
	return verify(filepath.Join(r.path(dir), data), r.PackSHA256)
}

func readReceipt(folder string) (release, error) {
	b, err := os.ReadFile(filepath.Join(folder, "installed.json"))
	if err != nil {
		return release{}, err
	}
	var r release
	if json.Unmarshal(b, &r) == nil && validVersion.MatchString(r.Version) && validHash.MatchString(r.PackSHA256) && r.Bytes == 0 {
		return r, nil // Embedded versions have no download metadata.
	}
	return parseRelease(b)
}

// A running Windows game can lock the PCK. Commit the verified pending
// package on relaunch, keeping the engine and any unrelated files in place.
func activate(folder string) error {
	pending := filepath.Join(folder, ".pending")
	info, err := os.Lstat(pending)
	if os.IsNotExist(err) {
		return nil
	}
	if err != nil {
		return err
	}
	if !info.IsDir() {
		return fmt.Errorf("invalid pending path")
	}
	next, err := readReceipt(pending)
	if err != nil {
		if os.IsNotExist(err) {
			return os.Remove(pending)
		}
		return err
	}
	src, dst := filepath.Join(pending, data), filepath.Join(folder, data)
	if _, err = os.Lstat(src); err == nil {
		if err = verify(src, next.PackSHA256); err != nil {
			return err
		}
		for i := 0; i < 50; i++ {
			if err = os.Rename(src, dst); err == nil {
				break
			}
			time.Sleep(100 * time.Millisecond)
		}
		if err != nil {
			return err
		}
	} else if !os.IsNotExist(err) {
		return err
	}
	// Recover if power was lost between the two renames.
	if err = verify(dst, next.PackSHA256); err != nil {
		return err
	}
	if err = os.Rename(filepath.Join(pending, "installed.json"), filepath.Join(folder, "installed.json")); err != nil {
		return err
	}
	return os.Remove(pending)
}

func fetch(name string, max int64, timeout time.Duration) ([]byte, error) {
	client := http.Client{Timeout: timeout, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	res, err := client.Get(feed + name)
	if err != nil {
		return nil, err
	}
	defer res.Body.Close()
	if res.StatusCode != 200 {
		return nil, fmt.Errorf("GitHub HTTP %d", res.StatusCode)
	}
	var reader io.Reader = io.LimitReader(res.Body, max+1)
	b, err := io.ReadAll(reader)
	if int64(len(b)) > max {
		return nil, fmt.Errorf("下載超過預期大小")
	}
	return b, err
}
func unpack(r release, b []byte) ([]byte, error) {
	if int64(len(b)) != r.Bytes || fmt.Sprintf("%x", sha256.Sum256(b)) != r.ZipSHA256 {
		return nil, fmt.Errorf("更新檔 SHA-256 驗證失敗")
	}
	z, err := zip.NewReader(bytes.NewReader(b), int64(len(b)))
	if err != nil {
		return nil, err
	}
	f, err := z.Open("DSR-TW-Setup.pck")
	if err != nil {
		return nil, err
	}
	defer f.Close()
	buf, err := io.ReadAll(io.LimitReader(f, limit+1))
	if len(buf) == 0 || len(buf) > limit {
		return nil, fmt.Errorf("補丁大小異常")
	}
	return buf, err
}
