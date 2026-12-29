#!/bin/sh
set -eu

OUT=${1:-"qnap-target-info-$(date -u +%Y%m%dT%H%M%SZ).txt"}
umask 077

{
    printf '%s\n' 'QNAP Mellanox Diagnostics - target inventory'
    printf 'Collected UTC: %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ' 2>/dev/null || date)"
    printf '\n%s\n' '[System]'
    uname -a

    if [ -r /etc/version ]; then
        printf '\n%s\n' '[/etc/version]'
        cat /etc/version
    fi

    if [ -r /etc/config/uLinux.conf ]; then
        printf '\n%s\n' '[QTS fields]'
        grep -E '^(Model|Version|Build Number|BuildNumber|Internal Model)=' /etc/config/uLinux.conf || true
    fi

    printf '\n%s\n' '[Userspace ABI]'
    if command -v getconf >/dev/null 2>&1; then
        getconf GNU_LIBC_VERSION 2>&1 || true
    fi
    if command -v ldd >/dev/null 2>&1; then
        ldd --version 2>&1 | sed -n '1,2p'
    fi

    printf '\n%s\n' '[Mellanox PCI devices]'
    if command -v lspci >/dev/null 2>&1; then
        lspci -nn -d 15b3: 2>&1 || true
    else
        found=0
        for dev in /sys/bus/pci/devices/*; do
            [ -r "$dev/vendor" ] || continue
            [ "$(cat "$dev/vendor")" = '0x15b3' ] || continue
            found=1
            printf '%s vendor=%s device=%s subsystem_vendor=%s subsystem_device=%s\n' \
                "${dev##*/}" \
                "$(cat "$dev/vendor" 2>/dev/null || true)" \
                "$(cat "$dev/device" 2>/dev/null || true)" \
                "$(cat "$dev/subsystem_vendor" 2>/dev/null || true)" \
                "$(cat "$dev/subsystem_device" 2>/dev/null || true)"
        done
        [ "$found" -eq 1 ] || printf '%s\n' 'No Mellanox PCI function found in sysfs.'
    fi

    printf '\n%s\n' '[Loaded Mellanox/RDMA modules]'
    if command -v lsmod >/dev/null 2>&1; then
        lsmod | grep -E '^(mlx[45]|ib_|rdma|iscsi_target|target_core)' || true
    else
        grep -E '^(mlx[45]|ib_|rdma|iscsi_target|target_core)' /proc/modules 2>/dev/null || true
    fi
} > "$OUT"

chmod 600 "$OUT"
printf 'Wrote %s\n' "$OUT"
