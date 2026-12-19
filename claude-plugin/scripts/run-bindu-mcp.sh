#!/bin/sh
# Portable launcher for Bindu's design-time MCP server (bindu-mcp-plugin --mcp-stdio).
# Resolves bindu-mcp-plugin even when Bindu is not installed in $HOME or uses a custom version/root.
# Also auto-exports BINDU_BASE_DIR pointing to the active release directory so validate_message_types
# and bindu://docs/BINDU.md locate public/console/schema/ and public/console/docs/ cleanly.
# Never write diagnostics to stdout (reserved strictly for MCP JSON-RPC 2.0).

set -eu

find_latest_in_root() {
    root_dir="$1"
    [ -n "$root_dir" ] || return 1
    [ -d "$root_dir" ] || return 1

    candidates=""
    for sub in \
        "$root_dir/runtime/plugins.d/bpr/bindu-mcp-plugin" \
        "$root_dir/plugins.d/bpr/bindu-mcp-plugin"
    do
        [ -d "$sub" ] || continue
        for bin in "$sub"/*/bindu-mcp-plugin "$sub/bindu-mcp-plugin"; do
            if [ -f "$bin" ] && [ -x "$bin" ]; then
                if [ -z "$candidates" ]; then
                    candidates="$bin"
                else
                    candidates="$candidates
$bin"
                fi
            fi
        done
    done

    [ -n "$candidates" ] || return 1
    if printf '1\n2\n' | sort -V >/dev/null 2>&1; then
        printf '%s\n' "$candidates" | sort -V | tail -n 1
    else
        printf '%s\n' "$candidates" | sort | tail -n 1
    fi
}

find_base_dir_for_root() {
    root_dir="$1"
    [ -n "$root_dir" ] || return 1
    [ -d "$root_dir" ] || return 1

    # Prefer active symlink <root>/current if it holds public/console/schema
    if [ -d "$root_dir/current/public/console/schema" ]; then
        if command -v readlink >/dev/null 2>&1; then
            readlink -f "$root_dir/current" 2>/dev/null || printf '%s\n' "$root_dir/current"
        else
            printf '%s\n' "$root_dir/current"
        fi
        return 0
    fi

    # Otherwise pick the latest versioned release directory under <root>/releases/*
    if [ -d "$root_dir/releases" ]; then
        rels=""
        for d in "$root_dir/releases"/*; do
            if [ -d "$d/public/console/schema" ]; then
                if [ -z "$rels" ]; then
                    rels="$d"
                else
                    rels="$rels
$d"
                fi
            fi
        done
        if [ -n "$rels" ]; then
            if printf '1\n2\n' | sort -V >/dev/null 2>&1; then
                printf '%s\n' "$rels" | sort -V | tail -n 1
            else
                printf '%s\n' "$rels" | sort | tail -n 1
            fi
            return 0
        fi
    fi

    # Fallback: <root> itself if it contains public/console/schema
    if [ -d "$root_dir/public/console/schema" ]; then
        printf '%s\n' "$root_dir"
        return 0
    fi

    return 1
}

found=""
found_root=""

# 1. Explicit binary path override
if [ -n "${BINDU_MCP_PLUGIN:-}" ] && [ -x "$BINDU_MCP_PLUGIN" ]; then
    found="$BINDU_MCP_PLUGIN"
fi

# 2. Explicit BINDU_ROOT / BINDU_HOME overrides
if [ -z "$found" ] && [ -n "${BINDU_ROOT:-}" ]; then
    found="$(find_latest_in_root "$BINDU_ROOT" || true)"
    [ -n "$found" ] && found_root="$BINDU_ROOT"
fi
if [ -z "$found" ] && [ -n "${BINDU_HOME:-}" ]; then
    if found="$(find_latest_in_root "$BINDU_HOME/root")"; then
        found_root="$BINDU_HOME/root"
    elif found="$(find_latest_in_root "$BINDU_HOME")"; then
        found_root="$BINDU_HOME"
    else
        found=""
    fi
fi

# 3. Direct binary on PATH
if [ -z "$found" ] && command -v bindu-mcp-plugin >/dev/null 2>&1; then
    found="$(command -v bindu-mcp-plugin)"
fi

# 4. Derive from bindu-studio location on PATH
if [ -z "$found" ] && command -v bindu-studio >/dev/null 2>&1; then
    studio_bin="$(command -v bindu-studio)"
    if command -v readlink >/dev/null 2>&1; then
        studio_bin="$(readlink -f "$studio_bin" 2>/dev/null || printf '%s' "$studio_bin")"
    fi
    studio_dir="$(dirname "$studio_bin")"
    for parent in "$(dirname "$studio_dir")" "$(dirname "$(dirname "$studio_dir")")" "$(dirname "$(dirname "$(dirname "$studio_dir")")")"; do
        found="$(find_latest_in_root "$parent" || true)"
        if [ -n "$found" ]; then
            found_root="$parent"
            break
        fi
    done
fi

# 5. Derive from BINDU_CONFIG_PATH if set
if [ -z "$found" ] && [ -n "${BINDU_CONFIG_PATH:-}" ]; then
    cfg_dir="$(dirname "$BINDU_CONFIG_PATH")"
    for parent in "$cfg_dir" "$(dirname "$cfg_dir")" "$(dirname "$(dirname "$cfg_dir")")"; do
        found="$(find_latest_in_root "$parent" || true)"
        if [ -n "$found" ]; then
            found_root="$parent"
            break
        fi
    done
fi

# 6. Standard user and system-wide Bindu roots
if [ -z "$found" ]; then
    for root in \
        "${HOME:-}/.bindu/root" \
        "/opt/bindu/root" \
        "/usr/local/bindu/root" \
        "/var/lib/bindu/root" \
        "/srv/bindu/root"
    do
        [ -n "$root" ] || continue
        found="$(find_latest_in_root "$root" || true)"
        if [ -n "$found" ]; then
            found_root="$root"
            break
        fi
    done
fi

if [ -z "$found" ]; then
    printf '%s\n' \
        "bindu-mcp-plugin not found." \
        "Set BINDU_MCP_PLUGIN=/path/to/bindu-mcp-plugin or BINDU_ROOT=/path/to/bindu/root," \
        "or install Bindu 1.0.10+ (checked BINDU_MCP_PLUGIN, BINDU_ROOT, BINDU_HOME, PATH," \
        "bindu-studio sibling roots, BINDU_CONFIG_PATH, \$HOME/.bindu/root, /opt/bindu/root," \
        "/usr/local/bindu/root, /var/lib/bindu/root, /srv/bindu/root)." >&2
    exit 127
fi

# Workaround for Bindu 1.0.10 bindu-mcp-plugin: auto-export BINDU_BASE_DIR pointing to the
# active release directory when unset, so validate_message_types and bindu://docs/BINDU.md resolve.
if [ -z "${BINDU_BASE_DIR:-}" ]; then
    base_dir=""
    if [ -n "$found_root" ]; then
        base_dir="$(find_base_dir_for_root "$found_root" || true)"
    fi
    if [ -z "$base_dir" ]; then
        walk="$(dirname "$found")"
        i=0
        while [ "$i" -lt 7 ] && [ "$walk" != "/" ]; do
            base_dir="$(find_base_dir_for_root "$walk" || true)"
            [ -n "$base_dir" ] && break
            walk="$(dirname "$walk")"
            i=$((i + 1))
        done
    fi
    if [ -n "$base_dir" ]; then
        export BINDU_BASE_DIR="$base_dir"
    fi
fi

exec "$found" --mcp-stdio "$@"
