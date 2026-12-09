package geo

import (
	"archive/zip"
	"bytes"
	"context"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"testing"
)

func zipOf(name string, data []byte) []byte {
	var b bytes.Buffer
	w := zip.NewWriter(&b)
	f, _ := w.Create(name)
	f.Write(data)
	w.Close()
	return b.Bytes()
}

func TestUpdate(t *testing.T) {
	src := writeDataset(t, true)
	read := func(n string) []byte { b, _ := os.ReadFile(filepath.Join(src, n)); return b }
	srv := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/cities1000.zip":
			w.Write(zipOf(FileCities, read(FileCities)))
		case "/alternateNamesV2.zip":
			w.Write(zipOf("alternateNamesV2.txt", read(FileAltNames)))
		case "/" + FileAdmin1:
			w.Write(read(FileAdmin1))
		case "/" + FileCountries:
			w.Write(read(FileCountries))
		default:
			http.NotFound(w, r)
		}
	}))
	defer srv.Close()
	dst := filepath.Join(t.TempDir(), "geonames")
	if err := Update(context.Background(), UpdateOptions{Dir: dst, BaseURL: srv.URL, Client: srv.Client()}); err != nil {
		t.Fatal(err)
	}
	ix, err := Load(dst)
	if err != nil || ix.Len() != 4 {
		t.Fatalf("%v", err)
	}
	if p, _ := ix.Lookup(42.7, 23.3); p.CityBG == "" {
		t.Fatal("bg name missing after update")
	}
	ents, _ := os.ReadDir(dst)
	for _, e := range ents {
		if e.Name()[0] == '.' {
			t.Fatalf("staging leftovers: %s", e.Name())
		}
	}
	// A corrupt archive must leave the existing dataset untouched.
	bad := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) { w.Write([]byte("not a zip")) }))
	defer bad.Close()
	before := DatasetVersion(dst)
	if err := Update(context.Background(), UpdateOptions{Dir: dst, BaseURL: bad.URL, Client: bad.Client()}); err == nil {
		t.Fatal("expected error")
	}
	if DatasetVersion(dst) != before {
		t.Fatal("dataset changed by failed update")
	}
	// Plain http is refused.
	if err := Update(context.Background(), UpdateOptions{Dir: dst, BaseURL: "http://example.invalid/"}); err == nil {
		t.Fatal("http must be refused")
	}
}
