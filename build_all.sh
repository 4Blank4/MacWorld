#!/bin/bash
set -e

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
UNIVERSAL=false
NO_LAUNCH=false

for arg in "$@"; do
    case "$arg" in
        --universal) UNIVERSAL=true ;;
        --no-launch) NO_LAUNCH=true ;;
        -h|--help)
            echo "Usage: ./build_all.sh [--universal] [--no-launch]"
            echo "  --universal  Build Universal Binaries (arm64 + x86_64) via lipo when supported"
            echo "  --no-launch  Compile apps without opening them on screen"
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

TMP_DIR=$(mktemp -d)
EMPTY_MM="$TMP_DIR/empty.modulemap"
VFS_FILE="$TMP_DIR/vfs.yaml"
SHIM_BIN="$TMP_DIR/bin"
mkdir -p "$SHIM_BIN"
: > "$EMPTY_MM"

cleanup() {
    rm -rf "$TMP_DIR"
}
trap cleanup EXIT

cat > "$VFS_FILE" << EOF
{
  "version": 0,
  "roots": [
    {
      "type": "directory",
      "name": "/Library/Developer/CommandLineTools/usr/include/swift",
      "contents": [
        {
          "type": "file",
          "name": "module.modulemap",
          "external-contents": "$EMPTY_MM"
        }
      ]
    }
  ]
}
EOF

if [ "$NO_LAUNCH" = true ]; then
    cat > "$SHIM_BIN/open" << 'EOF'
#!/bin/sh
exit 0
EOF
    chmod +x "$SHIM_BIN/open"
fi

compile_target_arch() {
    local src="$1"
    local target="$2"
    local out="$3"
    local log="$TMP_DIR/compile_${target}.log"
    if ! swiftc -O -target "$target" "$src" -o "$out" -framework Cocoa 2>"$log"; then
        if grep -q "redefinition of module 'SwiftBridging'" "$log"; then
            swiftc -O -vfsoverlay "$VFS_FILE" -target "$target" "$src" -o "$out" -framework Cocoa
        else
            cat "$log" >&2
            return 1
        fi
    fi
}

# Collect all directories containing build.sh (MacWorldSource first, then Mac* scenes sorted)
BUILD_DIRS=()
if [ -f "$ROOT_DIR/MacWorldSource/build.sh" ]; then
    BUILD_DIRS+=("$ROOT_DIR/MacWorldSource")
fi
for d in "$ROOT_DIR"/Mac*; do
    [ -d "$d" ] || continue
    base=$(basename "$d")
    [ "$base" = "MacWorldSource" ] && continue
    [ "$base" = "MacWorld.app" ] && continue
    if [ -f "$d/build.sh" ]; then
        BUILD_DIRS+=("$d")
    fi
done

if [ ${#BUILD_DIRS[@]} -eq 0 ]; then
    echo "No build.sh targets found in $ROOT_DIR" >&2
    exit 1
fi

NAMES=()
STATUSES=()
ARCHS=()
HOST_ARCH=$(uname -m)

for dir in "${BUILD_DIRS[@]}"; do
    base=$(basename "$dir")
    echo ""
    echo "========================================"
    echo "Building $base ..."
    echo "========================================"

    chmod +x "$dir/build.sh"
    if [ "$NO_LAUNCH" = true ]; then
        if ! PATH="$SHIM_BIN:$PATH" bash -c "cd \"$dir\" && ./build.sh"; then
            NAMES+=("$base"); STATUSES+=("FAIL"); ARCHS+=("-")
            continue
        fi
    else
        if ! bash -c "cd \"$dir\" && ./build.sh"; then
            NAMES+=("$base"); STATUSES+=("FAIL"); ARCHS+=("-")
            continue
        fi
    fi

    if [ "$base" = "MacWorldSource" ]; then
        APP_PATH="$ROOT_DIR/MacWorld.app"
        EXEC_NAME="MacWorld"
        SRC_PATH="$dir/MacWorld.swift"
    else
        APP_PATH="$dir/$base.app"
        EXEC_NAME="$base"
        SRC_PATH="$dir/$base.swift"
    fi

    OUT_BIN="$APP_PATH/Contents/MacOS/$EXEC_NAME"
    BUILT_ARCH="$HOST_ARCH"

    if [ "$UNIVERSAL" = true ] && [ -f "$SRC_PATH" ] && [ -f "$OUT_BIN" ]; then
        ARM_BIN="$TMP_DIR/${EXEC_NAME}_arm64"
        X86_BIN="$TMP_DIR/${EXEC_NAME}_x86_64"
        if compile_target_arch "$SRC_PATH" "arm64-apple-macos12.0" "$ARM_BIN" && \
           compile_target_arch "$SRC_PATH" "x86_64-apple-macos12.0" "$X86_BIN"; then
            lipo -create "$ARM_BIN" "$X86_BIN" -output "$OUT_BIN"
            chmod +x "$OUT_BIN"
            touch "$APP_PATH"
            BUILT_ARCH="universal (arm64+x86_64)"
        else
            echo "Warning: Universal build failed for $base; falling back to host arch ($HOST_ARCH)." >&2
        fi
    fi

    NAMES+=("$base")
    STATUSES+=("OK")
    ARCHS+=("$BUILT_ARCH")
done

echo ""
echo "========================================"
echo "Build Summary"
echo "========================================"
printf "%-18s %-8s %s\n" "Target" "Status" "Architecture"
printf "%-18s %-8s %s\n" "------------------" "--------" "------------------------"
FAIL_COUNT=0
for i in "${!NAMES[@]}"; do
    printf "%-18s %-8s %s\n" "${NAMES[$i]}" "${STATUSES[$i]}" "${ARCHS[$i]}"
    [ "${STATUSES[$i]}" != "OK" ] && FAIL_COUNT=$((FAIL_COUNT + 1))
done

echo ""
echo "Next step: Open $ROOT_DIR/MacWorld.app to launch and switch scenes!"
exit "$FAIL_COUNT"
