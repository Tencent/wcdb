#!/bin/bash
#
# Generate the flat public-header directories consumed by Swift Package Manager.
#
# SwiftPM exposes a C/ObjC/C++ target's clang module through a single flat
# `include` directory (plus a module.modulemap). WCDB's interfaces, however,
# are laid out across many subdirectories and include each other by bare file
# name (e.g. `#include "Database.hpp"`). This script mirrors that layout into
# a flat directory of symlinks, the same convention already used by
# `src/bridge/include`.
#
# Usage:
#   bash tools/generate_spm_headers.sh
#
set -euo pipefail

Root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$Root"

# generate <include_dir> <module_name> <umbrella_header> <git-pathspec>...
generate() {
    local include_dir="$1"; shift
    local module_name="$1"; shift
    local umbrella="$1"; shift

    local files
    files=$(git ls-files "$@" | grep -v '/tests/' || true)
    if [ -z "$files" ]; then
        echo "[$include_dir] no files matched" >&2
        exit 1
    fi

    # A flat layout cannot represent duplicate basenames.
    local dup
    dup=$(echo "$files" | xargs -n1 basename | sort | uniq -d)
    if [ -n "$dup" ]; then
        echo "[$include_dir] basename collision(s):" >&2
        echo "$dup" >&2
        exit 1
    fi

    rm -rf "$include_dir"
    mkdir -p "$include_dir"

    local f base rel
    while IFS= read -r f; do
        base=$(basename "$f")
        rel=$(python3 -c "import os.path;print(os.path.relpath('$f','$include_dir'))")
        ln -sf "$rel" "$include_dir/$base"
    done <<< "$files"

    cat > "$include_dir/module.modulemap" <<EOF
module $module_name {
    requires objc

    module All {
        header "$umbrella"
        export *
        requires cplusplus17
    }
}
EOF

    echo "[$include_dir] $(echo "$files" | wc -l | tr -d ' ') headers -> module $module_name"
}

# WCDBCpp: C++ interface plus the common headers it re-exports.
generate "src/cpp/include" "WCDBCpp" "WCDBCpp.h" \
    'src/cpp/*.h' 'src/cpp/*.hpp' 'src/cpp/**/*.h' 'src/cpp/**/*.hpp' \
    'src/common/*.h' 'src/common/*.hpp' 'src/common/**/*.h' 'src/common/**/*.hpp'

# WCDBObjc: Objective-C interface plus the common headers it re-exports. The
# full header tree is exposed here (including src/objc/core headers) so that the
# umbrella header's bare includes resolve; the objc target only excludes the
# core *sources*, which are compiled by the objc-core target.
generate "src/objc/include" "WCDBObjc" "WCDBObjc.h" \
    'src/objc/*.h' 'src/objc/*.hpp' 'src/objc/**/*.h' 'src/objc/**/*.hpp' \
    'src/common/*.h' 'src/common/*.hpp' 'src/common/**/*.h' 'src/common/**/*.hpp'

echo "Done."
