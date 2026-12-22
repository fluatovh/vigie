# Versions figées (§10 du plan). Toute mise à jour est un commit dédié avec le coût en Mo.
ALPINE_VERSION    := 3.25.1
ALPINE_BRANCH     := v3.25
ALPINE_MIRROR     := https://dl-cdn.alpinelinux.org/alpine
KERNEL_FLAVOR     := virt
# Paquet noyau Alpine (fournit vmlinuz, modules du modloop et base de l'initramfs mkinitfs)
LINUX_PKG_VERSION := 7.3.10-r0
GO_IMAGE          := golang:1.27.5-alpine3.25
GOVC_VERSION      := 0.56.2
