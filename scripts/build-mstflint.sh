#!/bin/bash
set -euo pipefail

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
WORK_DIR=${WORK_DIR:-"${RUNNER_TEMP:-/tmp}/qnap-mellanox-build"}
TOOLCHAIN_URL='https://downloads.sourceforge.net/project/qosgpl/QNAP%20NAS%20Tool%20Chains/Cross%20Toolchain%20SDK%20%28x86%29%2020180115.tgz'
TOOLCHAIN_SHA256='b7d5c135a9dc7ae746b91dfd6026edf46d488f105b7e40457a873df7ce6bfc8b'
MSTFLINT_TAG='v4.31.0-1'
MSTFLINT_COMMIT='42be686187316e9d809c8c81eca546fab6ee1746'

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR/toolchain" "$WORK_DIR/source" "$WORK_DIR/stage"

curl --fail --location --retry 3 "$TOOLCHAIN_URL" -o "$WORK_DIR/qnap-toolchain.tgz"
printf '%s  %s\n' "$TOOLCHAIN_SHA256" "$WORK_DIR/qnap-toolchain.tgz" | sha256sum --check
tar -xzf "$WORK_DIR/qnap-toolchain.tgz" -C "$WORK_DIR/toolchain"

GCC=$(find "$WORK_DIR/toolchain" \( -type f -o -type l \) -path '*/bin/*gcc' | sort | head -n 1 || true)
if [ -z "$GCC" ] || [ ! -x "$GCC" ]; then
    printf '%s\n' 'Could not locate an executable GCC in the QNAP x86 toolchain.' >&2
    find "$WORK_DIR/toolchain" -maxdepth 5 \( -type f -o -type l \) >&2
    exit 1
fi

TOOLCHAIN_BIN=${GCC%/*}
GCC_NAME=${GCC##*/}
CROSS_PREFIX=${GCC_NAME%gcc}
export PATH="$TOOLCHAIN_BIN:$PATH"
export CC="${CROSS_PREFIX}gcc"
export CXX="${CROSS_PREFIX}g++"
export AR="${CROSS_PREFIX}ar"
export RANLIB="${CROSS_PREFIX}ranlib"
export STRIP="${CROSS_PREFIX}strip"

TARGET_TRIPLE=$("$CC" -dumpmachine)
printf 'QNAP toolchain: %s\n' "$TARGET_TRIPLE"
"$CC" --version | head -n 1

git clone --quiet --depth 1 --branch "$MSTFLINT_TAG" https://github.com/Mellanox/mstflint.git "$WORK_DIR/source/mstflint"
ACTUAL_COMMIT=$(git -C "$WORK_DIR/source/mstflint" rev-parse HEAD)
if [ "$ACTUAL_COMMIT" != "$MSTFLINT_COMMIT" ]; then
    printf 'Unexpected mstflint commit: %s\n' "$ACTUAL_COMMIT" >&2
    exit 1
fi

cd "$WORK_DIR/source/mstflint"
./autogen.sh
mkdir build
cd build

../configure \
    --build="$(gcc -dumpmachine)" \
    --host="$TARGET_TRIPLE" \
    --prefix=/usr \
    --disable-dc \
    --disable-fw-mgr \
    --disable-inband \
    --disable-rdmem \
    --disable-adb-generic-tools \
    --disable-openssl \
    --disable-xml2 \
    --enable-all-static \
    --enable-static-libstdcpp

make -j2
make DESTDIR="$WORK_DIR/stage" install

for binary in "$WORK_DIR"/stage/usr/bin/*; do
    [ -f "$binary" ] || continue
    "$STRIP" "$binary"
    max_glibc=$(readelf --version-info "$binary" 2>/dev/null \
        | sed -n 's/.*Name: \(GLIBC_[0-9.]*\).*/\1/p' \
        | sort -V | tail -n 1)
    if [ -n "$max_glibc" ] && [ "$(printf '%s\n' GLIBC_2.21 "$max_glibc" | sort -V | tail -n 1)" != 'GLIBC_2.21' ]; then
        printf 'Binary %s requires %s, above QTS target GLIBC_2.21.\n' "$binary" "$max_glibc" >&2
        exit 1
    fi
done

mkdir -p "$ROOT_DIR/package/x86_64" "$ROOT_DIR/package/shared/share/doc/QNAPMellTools"
cp -a "$WORK_DIR/stage/usr/." "$ROOT_DIR/package/x86_64/"
cp "$WORK_DIR/source/mstflint/LICENSE" "$ROOT_DIR/package/shared/share/doc/QNAPMellTools/"
cp "$WORK_DIR/source/mstflint/COPYING" "$ROOT_DIR/package/shared/share/doc/QNAPMellTools/"
printf 'mstflint_tag=%s\nmstflint_commit=%s\nqnap_toolchain_sha256=%s\n' \
    "$MSTFLINT_TAG" "$MSTFLINT_COMMIT" "$TOOLCHAIN_SHA256" \
    > "$ROOT_DIR/package/shared/share/doc/QNAPMellTools/SOURCE-REVISION"
chmod 755 "$ROOT_DIR/package/shared/bin/mellanox-query"
printf 'Installed staged files into %s/package/x86_64\n' "$ROOT_DIR"
