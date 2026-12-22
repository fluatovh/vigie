# Notes de version

## v1.3.0 — 18/12/2026

Passage à **Alpine 3.25**.

- **Alpine 3.25.1** et **noyau `linux-virt` 7.3.10** (6.18 jusqu'ici), busybox 1.38.0, musl 1.2.6,
  OpenSSL 3.5.10, iperf3 3.22.1. Go 1.27.5 compilé sur `golang:1.27.5-alpine3.25`.
- **Démarrage** : le module `nls_ascii` est ajouté à l'initramfs et au modloop. Sous le noyau 7.3, la
  partition de démarrage FAT ne se montait plus sans lui (« IO charset ascii not found »), ce qui
  bloquait le démarrage du qcow2 et de l'OVA.
- OVA : 45,9 Mo (+0,86 Mo, surtout le noyau).
- **Job de stockage à 256 Mo** : quand le noyau tue le processus de mesure faute de mémoire, le job
  échoue avec un message explicite (« probablement faute de mémoire : passez la VM à 384 Mo ») au lieu
  de « worker terminé anormalement : signal: killed ».

### Interface
- Traductions de la tournée vMotion, de l'historique et des graphiques : légendes des courbes, axes
  et infobulles (« temps (s) », « échantillon », « écho »…), nom de l'hôte dans le résumé, état et erreur des jobs
  dans l'historique. Le résumé d'un job sans mesure n'affiche plus « Hôte , datastore . ».

### Build et QA
- `lab-qa-i18n` échoue s'il reste du texte français affiché dans une autre langue.
- Les images Docker de build et de QA remplacées sont supprimées à chaque build (elles remplissaient
  le disque de la machine de build).
- Scripts de QA obsolètes retirés (`lab-qa-testdisk`, `lab-qa-bench`, `lab-qa-standard`).

## v1.2.2 — 17/12/2026

Mise à jour de sécurité, sans changement de fonction.

- **Noyau** `linux-virt` 6.18.68 et derniers paquets d'Alpine 3.24, dont **dropbear** 2026.95 (serveur
  SSH), busybox et ssl_client 1.37.0-r34, apk-tools 3.0.12, libffi 3.8.3, mdev-conf 4.10-r1.
- **Go 1.27.5** (correctifs de la bibliothèque standard).
- Dépendances : golang.org/x/crypto 0.61.0, golang.org/x/net 0.65.0, golang.org/x/sys 0.51.0.
- Release : sigstore/cosign-installer 4.1.4.

### Build et CI
- L'image Go est téléchargée avec nouvelles tentatives : une erreur 500 passagère de Docker Hub faisait
  échouer la CI.
- Alerte de mises à jour Alpine : l'appel à l'API GitHub est authentifié (refusé en 403 sur les runners
  partagés, aucune issue n'était ouverte) ; nombre de paquets mal affiché sous macOS.
- Test de la console `TestAddDiskWizard` : l'écran était vérifié avant la fin de l'adoption du disque
  sur une machine lente (échec intermittent).
- Scripts de QA du lab : API en HTTPS, parcours web en français.

## v1.2.1 — 01/12/2026

- **Noyau à jour à chaque build** : le paquet `linux-virt` restait en cache à sa première version
  téléchargée (v1.2.0 livrée avec 6.18.63 alors que la branche 3.24 proposait 6.18.65). Le build
  prend désormais toujours la version courante de la branche. Le conteneur de build est reconstruit
  à chaque fois avec `apk upgrade` (l'initramfs embarque ses outils).
- **Liste des paquets** embarqués publiée avec chaque release (`vigie-<version>-packages.txt`, dans
  `SHA256SUMS` signé) et affichée dans l'onglet À propos, avec les versions d'Alpine et du noyau.
- **Alerte de mises à jour** : workflow hebdomadaire qui ouvre ou met à jour une issue quand un
  paquet de la dernière release, le noyau, Alpine (correctif ou nouvelle branche) ou Go a une
  version plus récente (`scripts/alpine-updates.sh`).

## v1.2.0 — 30/11/2026

- **Empreinte minimale** : l'OVA passe de 2 vCPU et 1 Go à **1 vCPU et 256 Mo**, assez pour tout sauf
  les tests de stockage. Mesuré sous QEMU : au repos, 92 Mo restent disponibles à 256 Mo.
- **Avertissement avant un test de stockage** quand l'appliance est sous 2 vCPU ou sous 384 Mo
  (web : étapes Hôtes et Type de test ; console : écran du test local ; journal de chaque job de
  stockage, planifié compris). Le test reste possible. À 1 vCPU, le worker partage le processeur avec
  le serveur et le collecteur ; à 256 Mo, le worker (96 Mo dont son réservoir de 64 Mio) laisse
  2 Mo disponibles au pic, contre 125 Mo à 384 Mo.
- API : `GET /api/system/resources` (vCPU, mémoire, avertissements).
- Test avancé : « passer la VM à 4 vCPU » devient « ajouter des vCPU à la VM ».
- Console : mémoire affichée en Mio sous 1 Gio.
- CI : boot et interface testés au gabarit livré (1 vCPU, 256 Mo).

## v1.1.1 — 27/11/2026

- **OVA refusée par le client vSphere** (« Deploy OVF Template ») : « Value 'VirtualSCSI' of
  ResourceSubType element not found in [lsilogic, lsilogicsas] ». Le type d'OS invité déclaré
  (`otherLinux64Guest`) n'admet ni PVSCSI, ni SATA, ni vmxnet3 ; il devient `other4xLinux64Guest`
  (« Other 4.x or later Linux 64-bit », ESXi 6.7 et plus). `govc import.ova` ne faisait pas ce
  contrôle. Le build de l'OVA vérifie désormais le type d'OS. Les VM déjà déployées peuvent garder
  leur type ou passer à « Other 4.x or later Linux (64-bit) » (VM éteinte, Edit Settings → VM Options).
- Dépendance : golang.org/x/net 0.63.0.

## v1.1.0 — 26/11/2026

### Corrections
- **Session vCenter expirée** : après un redémarrage du vCenter, l'appliance gardait une session que
  le serveur ne reconnaissait plus et se croyait connectée ; chaque test planifié échouait
  (« The session is not authenticated »). La session est maintenant vérifiée toutes les 5 minutes et
  avant chaque test planifié, puis rétablie avec le mot de passe mémorisé.
- **Traductions de l'interface web** : environ 300 textes produits par le serveur (étapes et journal
  des jobs, détails des verdicts, erreurs, ping) restaient en français dans les autres langues. Ils
  sont au catalogue dans les 6 langues ; les nombres venus du serveur suivent le format de la langue.
- Moteur de traduction (console et web) : « %% » suivi d'une lettre n'est plus pris pour une variable
  (« at most 6,2 % over s step(s) ») ; à préfixe égal, le gabarit le plus précis l'emporte ; les
  gabarits imbriqués sur plus de trois niveaux sont traduits.
- Onglet Datastore performance : une déconnexion pendant la prévalidation des hôtes affichait
  « Cannot read properties of null (reading 'host') ».

### Documentation
- `docs/` : guide illustré de chaque fonction (mesure de datastore, surveillance et historique,
  réseau, réglages, console), captures prises sur un lab vSphere 8.
- Notes de conception (PLAN, STATUS) retirées du dépôt public.

### Tests
- Test Go : tout texte français du serveur doit figurer au catalogue (`TestServerTextsInCatalog`).
- Test d'interface de la CI : échec si un texte reste en français dans une autre langue.

## v1.0.1 — 25/11/2026

Première version publiée sur GitHub (le tag v1.0.0 n'a pas produit de release : la CI échouait sur
les runners GitHub).

- CI : Chromium démarre sur les runners GitHub (répertoire personnel dans /tmp).
- README en anglais.
- Contenu identique à v1.0.0 pour l'appliance, détaillé ci-dessous.

## v1.0.0 — 25/11/2026 (non publiée)

Première version complète de Vigie, appliance de diagnostic datastore et réseau pour vSphere.
Livrée en trois formats construits depuis le même média : OVA (45,1 Mo), qcow2 (≈ 45 Mo) et ISO live
BIOS/UEFI (≈ 50 Mo).

### Appliance
- Alpine Linux 3.24.4 en mode diskless (tout tourne en RAM), noyau `linux-virt` 6.18, binaire Go
  unique (Go 1.27.4, govmomi 0.56.2), graphiques uPlot 1.6.32 embarqués ; aucune dépendance réseau.
- Configuration par propriétés OVF (IP, DNS, NTP, nom d'hôte, mot de passe) ou par métadonnées cloud
  (NoCloud, config-drive, 169.254.169.254) ; DHCP par défaut.
- Certificat HTTPS auto-signé généré au premier démarrage, propre à chaque appliance ; empreinte
  affichée sur la console.
- Console façon DCUI : IP, mot de passe et empreinte affichés ; interface texte au clavier (80 × 25)
  avec tests réseau, tests de stockage sans vCenter, configuration réseau, mot de passe, langue,
  arrêt et redémarrage. SSH root par mot de passe.
- Interface et console en six langues : anglais (défaut), français, espagnol, italien, polonais,
  allemand.
- Outils inclus : open-vm-tools (ou qemu-guest-agent hors VMware), iperf3, nmap, tcpdump, ethtool,
  smartmontools, ipmitool.

### Mesure de datastore
- Connexion vSphere par l'API uniquement (vCenter ou ESXi), empreinte du certificat confirmée,
  contrôle des privilèges ; mot de passe mémorisable (chiffré) avec reconnexion automatique.
- Chemin NFS de l'hôte : vmk, vSwitch ou vDS, uplinks, voisins CDP/LLDP.
- Disque de test créé, vérifié (signature, identité, aucune écriture sur un disque non vérifié) et
  supprimé par l'appliance ; mode local pour adopter un disque ajouté à la main sans vCenter.
- Moteur de bench natif O_DIRECT (worker épinglé, données incompressibles renouvelées, histogrammes
  de latence) ; chaque résultat porte son profil d'I/O complet.
- Test standard : ligne de base, écriture puis lecture séquentielles, ratio TX/écrit corrigé,
  erreurs des vmnics (PerformanceManager et esxcli : CRC, trame, longueur, trames manquées),
  avertissements NFS de vmkernel.log, changements d'état de lien, latence vue par l'hôte ; verdict
  OK / ATTENTION / ALERTE selon un préréglage (all-flash, hybride, disques).
- Test avancé : IOPS et latences en 4 Kio aléatoire (lecture, écriture, mixte 70/30) à QD 1, 4, 16 et
  32, IOPS utiles sous un plafond de latence, contrôle croisé avec vSphere.
- vMotion de l'appliance et tournée de comparaison entre hôtes (alternance A/B/A/B, override DRS
  facultatif sur l'appliance seule).
- Rapport client HTML autonome, imprimable en A4, avant/après, logo et en-tête personnalisables.

### Surveillance
- Surveillance continue : test standard ou local planifié (15 min à 24 h), historique des mesures,
  carte Tendances, export CSV/JSON, rétention réglable (30 jours par défaut).
- Seuils des verdicts modifiables dans l'interface, conservés sur le disque de l'appliance.

### Réseau
- Ping et traceroute en direct, surveillance continue de cibles façon smokeping (historique d'un an),
  table ARP, iperf3 TCP/UDP entre deux appliances.

### API
- API JSON complète avec jetons (`Authorization: Bearer vg_…`), progression des jobs en Server-Sent
  Events, export des rapports et des mesures.

### Limites connues
- Ratio TX/écrit indirect, granularité de 20 s des compteurs vSphere (un test court peut le rendre
  non concluant).
- IOPS du test avancé influencées par le cache du serveur NFS ; certains paliers QD4 restent sans
  contrôle croisé vSphere (alignement sur les échantillons de 20 s).
- Erreurs d'émission de l'hôte invisibles (aucun switch n'est interrogé).
- Rapport client en français uniquement.
- ISO et qcow2 validés sous QEMU/KVM, pas encore sur un Proxmox ni un OpenStack réels.
