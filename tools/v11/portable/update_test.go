package main

import (
	"archive/zip"
	"bytes"
	"crypto/sha256"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestUpdate(t *testing.T) {
	var buf bytes.Buffer
	z := zip.NewWriter(&buf)
	w, _ := z.Create("DSR-TW-Setup.pck")
	w.Write([]byte("test"))
	z.Close()
	next := release{"8.10", "notes", fmt.Sprintf("%x", sha256.Sum256(buf.Bytes())), packHash, int64(buf.Len())}
	if rank("8.10") <= rank("8.9") || rank("../bad") != -1 {
		t.Fatal("rank")
	}
	payload, err := unpack(next, buf.Bytes())
	if err != nil || string(payload) != "test" {
		t.Fatal(err)
	}
	buf.Bytes()[0] ^= 1
	if _, err = unpack(next, buf.Bytes()); err == nil {
		t.Fatal("accepted corrupt patch")
	}
	if apply(t.TempDir(), version, next.ZipSHA256) == nil {
		t.Fatal("same version")
	}
}
func TestFailover(t *testing.T) {
	var calls []string
	srv := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		calls = append(calls, r.URL.Path)
		if r.URL.Path == "/missing" {
			w.WriteHeader(404)
			return
		}
		fmt.Fprint(w, r.URL.Path)
	}))
	defer srv.Close()
	for _, first := range []string{"/ok", "/missing", "/bad"} {
		calls = nil
		err := trySources(srv.Client(), []string{srv.URL + first, srv.URL + "/backup"}, func(body io.Reader) error {
			b, _ := io.ReadAll(body)
			if string(b) == "/bad" {
				return fmt.Errorf("digest mismatch")
			}
			return nil
		})
		expected := first
		if first != "/ok" {
			expected += ",/backup"
		}
		if err != nil || strings.Join(calls, ",") != expected {
			t.Fatal(calls, err)
		}
	}
	if trySources(srv.Client(), []string{srv.URL + "/missing", srv.URL + "/missing"}, func(io.Reader) error { return nil }) == nil {
		t.Fatal("both unavailable")
	}
}
