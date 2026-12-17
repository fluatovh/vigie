#!/usr/bin/env bash
# Mises à jour disponibles pour l'image, au format Markdown sur la sortie standard :
#   - paquets embarqués (liste vigie-<ver>-packages.txt d'une release) dont la branche Alpine figée
#     publie une version plus récente, noyau compris ;
#   - version de correctif Alpine (3.24.4 -> 3.24.5) et nouvelle branche stable (3.24 -> 3.25) ;
#   - version de Go plus récente que celle de GO_IMAGE.
# Usage : scripts/alpine-updates.sh [packages.txt]   (sans argument : liste de la dernière release
# GitHub). Code de sortie : 0 rien à faire, 10 mises à jour disponibles, autre = erreur.
set -euo pipefail
cd "$(dirname "$0")/.."
REPO=${GITHUB_REPOSITORY:-fluatovh/vigie}
mk() { sed -n "s/^$1[[:space:]]*:=[[:space:]]*//p" image/versions.mk; }
ALPINE_VERSION=$(mk ALPINE_VERSION); ALPINE_BRANCH=$(mk ALPINE_BRANCH); MIRROR=$(mk ALPINE_MIRROR)
GO_IMAGE=$(mk GO_IMAGE); GO_VERSION=$(echo "$GO_IMAGE" | sed 's/^golang:\([0-9.]*\)-.*/\1/')
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
get() { curl -fsSL --retry 3 -m 60 "$@"; }
# API GitHub : authentifiée quand GH_TOKEN existe (workflow) ; sans jeton, la limite de 60 requêtes/h par
# IP est souvent déjà atteinte sur les runners partagés (403 le 15/12/2026).
gh_api() { if [ -n "${GH_TOKEN:-}" ]; then get -H "Authorization: Bearer $GH_TOKEN" -H "Accept: application/vnd.github+json" "$@"; else get "$@"; fi; }

# liste des paquets de référence
PKGS=${1:-}
REF="au fichier $PKGS"; REFN="fichier $PKGS"
if [ -z "$PKGS" ]; then
	rel=$(gh_api "https://api.github.com/repos/$REPO/releases/latest")
	tag=$(echo "$rel" | jq -r .tag_name)
	url=$(echo "$rel" | jq -r '.assets[] | select(.name | endswith("-packages.txt")) | .browser_download_url' | head -n1)
	REF="à la release $tag"; REFN="release $tag"
	PKGS=$T/packages.txt
	if [ -n "$url" ]; then get -o "$PKGS" "$url"; else : > "$PKGS"; fi
fi

out=$T/out.md; n=0
say() { printf '%s\n' "$*" >> "$out"; }

# 1. paquets : version courante de la branche (main + community) contre la liste de référence
for repo in main community; do
	get "$MIRROR/$ALPINE_BRANCH/$repo/x86_64/APKINDEX.tar.gz" | tar -xzOf - APKINDEX 2>/dev/null |
		awk -F: '$1=="P"{p=$2} $1=="V"{print p, $2}'
done | sort -u -k1,1 > "$T/index.txt"
if [ -s "$PKGS" ]; then
	grep -v '^#' "$PKGS" | sort -k1,1 | join -a1 - "$T/index.txt" | awk 'NF==3 && $2!=$3 {print $1, $2, $3} NF==2 {print $1, $2, "(retiré de la branche)"}' > "$T/diff.txt"
	if [ -s "$T/diff.txt" ]; then
		c=$(wc -l < "$T/diff.txt" | tr -d " "); n=$((n + c))
		say "### Paquets mis à jour sur Alpine $ALPINE_BRANCH ($c)"
		say ""
		say "Par rapport $REF. Un nouveau build les embarque automatiquement."
		say ""
		say "| Paquet | Dans l'image | Disponible |"
		say "|---|---|---|"
		while read -r p a b; do
			[ "${p#linux-}" != "$p" ] && p="**$p** (noyau)"
			say "| $p | $a | $b |"
		done < "$T/diff.txt"
		say ""
	fi
else
	say "### Paquets"
	say ""
	say "Aucune liste de paquets à comparer ($REFN ; la liste est publiée avec les releases à partir de la v1.2.1)."
	say ""
	n=$((n + 1))
fi

# 2. versions Alpine : correctif de la branche figée, nouvelle branche stable
yaml_version() { get "$1" | sed -n 's/^ *version: *//p' | head -n1; }
latest_point=$(yaml_version "$MIRROR/$ALPINE_BRANCH/releases/x86_64/latest-releases.yaml")
latest_stable=$(yaml_version "$MIRROR/latest-stable/releases/x86_64/latest-releases.yaml")
stable_branch=v$(echo "$latest_stable" | cut -d. -f1,2)
if [ -n "$latest_point" ] && [ "$latest_point" != "$ALPINE_VERSION" ]; then
	n=$((n + 1))
	say "### Alpine $latest_point disponible (image : $ALPINE_VERSION)"
	say ""
	say "Version de correctif de la branche $ALPINE_BRANCH : changer \`ALPINE_VERSION\` dans \`image/versions.mk\` (README, « Updating Alpine »)."
	say ""
fi
if [ -n "$latest_stable" ] && [ "$stable_branch" != "$ALPINE_BRANCH" ]; then
	n=$((n + 1))
	say "### Nouvelle branche stable : Alpine $latest_stable ($stable_branch, image : $ALPINE_BRANCH)"
	say ""
	say "Changement de branche : \`ALPINE_VERSION\`, \`ALPINE_BRANCH\`, \`LINUX_PKG_VERSION\`, \`GO_IMAGE\`, puis vérifier le world et les modules noyau (README, « Updating Alpine »)."
	say ""
fi

# 3. Go : dernière version stable de la même série (correctifs de sécurité de la bibliothèque standard)
series=$(echo "$GO_VERSION" | cut -d. -f1,2)
latest_go=$(get "https://go.dev/dl/?mode=json" | jq -r --arg s "go$series" '[.[] | select(.stable) | .version | select(startswith($s + ".") or . == $s)][0] // empty' | sed 's/^go//')
newest_go=$(get "https://go.dev/dl/?mode=json" | jq -r '[.[] | select(.stable)][0].version' | sed 's/^go//')
if [ -n "$latest_go" ] && [ "$latest_go" != "$GO_VERSION" ]; then
	n=$((n + 1))
	say "### Go $latest_go disponible (image : $GO_VERSION)"
	say ""
	say "Correctif de Go : changer \`GO_IMAGE\` dans \`image/versions.mk\` (et la directive \`go\` de \`go.mod\` si besoin)."
	say ""
fi
if [ -n "$newest_go" ] && [ "$(echo "$newest_go" | cut -d. -f1,2)" != "$series" ]; then
	say "Nouvelle série Go : $newest_go (image : série $series)."
	say ""
fi

if [ "$n" = 0 ]; then
	echo "Image à jour par rapport $REF : Alpine $ALPINE_VERSION ($ALPINE_BRANCH), Go $GO_VERSION."
	exit 0
fi
cat "$out"
say_ref="Référence : $REFN ; Alpine $ALPINE_VERSION ($ALPINE_BRANCH) ; Go $GO_VERSION ; miroir $MIRROR."
echo "_${say_ref}_"
exit 10
