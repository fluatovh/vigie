package bench

import (
	"context"
	"os"
	"path/filepath"
	"testing"
)

// Un worker tué par SIGKILL (OOM du noyau) doit donner une erreur qui parle de mémoire.
func TestRunnerWorkerKilled(t *testing.T) {
	bin := filepath.Join(t.TempDir(), "fake-vigie")
	if err := os.WriteFile(bin, []byte("#!/bin/sh\nkill -9 $$\n"), 0o755); err != nil {
		t.Fatal(err)
	}
	rep, err := (&Runner{Binary: bin}).Run(context.Background(), Request{}, nil)
	if err == nil || err.Error() != ErrWorkerKilled {
		t.Fatalf("erreur = %v, attendu %q", err, ErrWorkerKilled)
	}
	if rep == nil || rep.Error != ErrWorkerKilled {
		t.Fatalf("rapport = %+v", rep)
	}
}
