package cilium

import (
	"archive/tar"
	"bytes"
	"compress/gzip"
	"fmt"
	"strings"
	"testing"
)

// An entry that is neither a directory nor a regular file used to crash the
// adapter: the error was built from a nil error.
func TestTarxzfUnsupportedEntry(t *testing.T) {
	for _, header := range []*tar.Header{
		{Name: "link", Typeflag: tar.TypeSymlink, Linkname: "target"},
		{Name: "hardlink", Typeflag: tar.TypeLink, Linkname: "target"},
		{Name: "fifo", Typeflag: tar.TypeFifo},
	} {
		t.Run(header.Name, func(t *testing.T) {
			var archive bytes.Buffer
			gz := gzip.NewWriter(&archive)
			tw := tar.NewWriter(gz)
			if err := tw.WriteHeader(header); err != nil {
				t.Fatal(err)
			}
			if err := tw.Close(); err != nil {
				t.Fatal(err)
			}
			if err := gz.Close(); err != nil {
				t.Fatal(err)
			}

			err := tarxzf(t.TempDir(), &archive)
			if err == nil {
				t.Fatal("expected an error for an unsupported entry")
			}
			if !strings.Contains(err.Error(), header.Name) {
				t.Errorf("error %q does not name the entry %q", err, header.Name)
			}
			if wantType := fmt.Sprintf("of type %q", header.Typeflag); !strings.Contains(err.Error(), wantType) {
				t.Errorf("error %q does not contain %q", err, wantType)
			}
		})
	}
}
