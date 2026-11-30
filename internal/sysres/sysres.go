// Package sysres décrit les ressources de l'appliance (vCPU, mémoire) et ce qu'elles impliquent
// pour les tests de stockage. L'appliance est livrée au plus petit gabarit qui démarre ; les tests
// de stockage en demandent un peu plus, et l'interface le signale sans rien bloquer.
package sysres

import (
	"fmt"
	"os"
	"runtime"
	"strconv"
	"strings"
)

const (
	// BenchVCPU : en dessous, le worker de mesure partage son processeur avec le serveur et le
	// collecteur ; les latences du test avancé (quelques centaines de µs) en sont faussées.
	BenchVCPU = 2
	// BenchMemMiB : mémoire totale vue par Linux en dessous de laquelle un test de stockage frôle le
	// manque de mémoire. Mesuré sous QEMU (1 vCPU, test local) : VM de 256 Mo (215 Mio vus par Linux),
	// worker 96 Mio dont le réservoir de 64 Mio, il reste 2 Mio disponibles au pic ; VM de 384 Mo,
	// il en reste 125 Mio.
	BenchMemMiB = 320
	// BenchVMMemMB : taille de VM conseillée pour les tests de stockage.
	BenchVMMemMB = 384
)

// Info est l'état exposé à l'interface.
type Info struct {
	VCPU     int      `json:"vcpus"`
	MemMiB   int      `json:"mem_mib"`
	Warnings []string `json:"warnings"` // en français, traduits par le catalogue
}

// Read lit les ressources courantes.
func Read() Info {
	i := Info{VCPU: runtime.NumCPU(), MemMiB: memTotalMiB("/proc/meminfo")}
	i.Warnings = Warnings(i.VCPU, i.MemMiB)
	return i
}

// Warnings renvoie les avertissements pour un test de stockage (vide si les ressources suffisent).
func Warnings(vcpu, memMiB int) []string {
	w := []string{}
	if vcpu > 0 && vcpu < BenchVCPU {
		w = append(w, "L'appliance n'a qu'un vCPU : la mesure partage le processeur avec le reste de l'appliance et les latences peuvent être surestimées. Ajoutez un vCPU à la VM (2 au total) pour un résultat fiable.")
	}
	if memMiB > 0 && memMiB < BenchMemMiB {
		w = append(w, fmt.Sprintf("L'appliance ne dispose que de %d Mo de mémoire utilisable : un test de stockage risque d'en manquer. Passez la VM à %d Mo pour un résultat fiable.", memMiB, BenchVMMemMB))
	}
	return w
}

// ShortWarnings : les mêmes avertissements en une ou deux lignes, pour la console (80 × 25).
func ShortWarnings(i Info) []string {
	w := []string{}
	if i.VCPU > 0 && i.VCPU < BenchVCPU {
		w = append(w, "! 1 vCPU : latences possiblement surestimées. Conseillé : 2 vCPU.")
	}
	if i.MemMiB > 0 && i.MemMiB < BenchMemMiB {
		w = append(w, fmt.Sprintf("! %d Mio de mémoire : le test risque d'en manquer. Conseillé : %d Mo.", i.MemMiB, BenchVMMemMB))
	}
	return w
}

func memTotalMiB(path string) int {
	b, err := os.ReadFile(path)
	if err != nil {
		return 0
	}
	for _, l := range strings.Split(string(b), "\n") {
		if f := strings.Fields(l); len(f) >= 2 && f[0] == "MemTotal:" {
			kb, _ := strconv.Atoi(f[1])
			return kb / 1024
		}
	}
	return 0
}
