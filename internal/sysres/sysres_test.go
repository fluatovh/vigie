package sysres

import (
	"os"
	"path/filepath"
	"testing"
)

func TestWarnings(t *testing.T) {
	cases := []struct {
		vcpu, mem, want int
	}{
		{2, 1024, 0}, {2, 340, 0}, {1, 1024, 1}, {2, 215, 1}, {1, 215, 2}, {0, 0, 0},
	}
	for _, c := range cases {
		if got := Warnings(c.vcpu, c.mem); len(got) != c.want {
			t.Errorf("Warnings(%d, %d) = %q, attendu %d avertissement(s)", c.vcpu, c.mem, got, c.want)
		}
	}
}

func TestMemTotal(t *testing.T) {
	p := filepath.Join(t.TempDir(), "meminfo")
	os.WriteFile(p, []byte("MemTotal:         220412 kB\nMemFree:          63000 kB\n"), 0o644)
	if got := memTotalMiB(p); got != 215 {
		t.Fatalf("memTotalMiB = %d, attendu 215", got)
	}
	if got := memTotalMiB(filepath.Join(t.TempDir(), "absent")); got != 0 {
		t.Fatalf("fichier absent : %d", got)
	}
}
