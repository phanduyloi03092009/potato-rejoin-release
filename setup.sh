#!/usr/bin/env bash
# Potato Rejoin Commercial v1.0.0 - Termux Customer Installer
# Downloads ONLY potato-loader.pyz + native ARM64 _potato_shield.abi3.so (zero readable source).
#
# One-line install:
#   . <(curl -fsSL https://raw.githubusercontent.com/phanduyloi03092009/potato-rejoin-release/refs/heads/main/setup.sh)

POTATO_PUBLIC_REPO="${POTATO_PUBLIC_REPO:-phanduyloi03092009/potato-rejoin-release}"
POTATO_PUBLIC_BRANCH="${POTATO_PUBLIC_BRANCH:-main}"
POTATO_RAW_BASE="${POTATO_RAW_BASE:-}"

_potato_commercial_setup() {
    local raw_prefix="${PREFIX:-}"
    local termux_prefix=""
    local raw_base="${POTATO_RAW_BASE:-}"
    local public_repo="${POTATO_PUBLIC_REPO:-}"
    local public_branch="${POTATO_PUBLIC_BRANCH:-main}"
    local local_dir=""
    local skip_pkg=0
    local skip_storage=0
    local no_launch=0
    local launch_shouko=0

    while [ "$#" -gt 0 ]; do
        case "$1" in
            --raw-base)
                [ "$#" -ge 2 ] || { printf '[ERROR] Missing URL after --raw-base\n' >&2; return 1; }
                raw_base="$2"
                shift 2
                ;;
            --repo)
                [ "$#" -ge 2 ] || { printf '[ERROR] Missing USER/REPO after --repo\n' >&2; return 1; }
                public_repo="$2"
                shift 2
                ;;
            --branch)
                [ "$#" -ge 2 ] || { printf '[ERROR] Missing branch after --branch\n' >&2; return 1; }
                public_branch="$2"
                shift 2
                ;;
            --local-dir)
                [ "$#" -ge 2 ] || { printf '[ERROR] Missing directory after --local-dir\n' >&2; return 1; }
                local_dir="$2"
                shift 2
                ;;
            --skip-pkg)
                skip_pkg=1
                shift
                ;;
            --skip-storage)
                skip_storage=1
                shift
                ;;
            --no-launch)
                no_launch=1
                shift
                ;;
            --shouko)
                launch_shouko=1
                shift
                ;;
            -h|--help)
                cat <<'EOF'
Potato Rejoin Commercial - Termux Customer Setup

Usage:
  . <(curl -fsSL https://raw.githubusercontent.com/<USER>/<REPO>/refs/heads/main/setup.sh)
  bash setup.sh [OPTIONS]

Options:
  --repo <USER/REPO>   Public release repository hosting potato-loader.pyz & bin/aarch64/_potato_shield.abi3.so
  --branch <BRANCH>    Branch name (default: main)
  --raw-base <URL>     Explicit base URL override
  --local-dir <DIR>    Install offline from a local dist_public directory
  --skip-pkg           Skip Termux pkg install
  --skip-storage       Skip termux-setup-storage
  --no-launch          Install commands without launching interactive menu
  --shouko             Launch Shouko UI after install
EOF
                return 0
                ;;
            *)
                printf '[WARN] Ignoring unknown option: %s\n' "$1" >&2
                shift
                ;;
        esac
    done

    export TERMUX_PKG_NO_MIRROR_SELECT=1
    export DEBIAN_FRONTEND=noninteractive
    export TERM="${TERM:-xterm-256color}"

    printf '=== Potato Rejoin v1.0.0 - Cai Dat Nhanh ===\n'

    local is_termux=0
    case "$raw_prefix" in
        *com.termux*) is_termux=1 ;;
    esac
    if [ -n "${TERMUX_VERSION:-}" ] || [ -d "/data/data/com.termux/files/usr" ]; then
        is_termux=1
    fi
    if [ "$is_termux" -eq 1 ]; then
        termux_prefix="${raw_prefix:-/data/data/com.termux/files/usr}"
    elif [ -n "$raw_prefix" ]; then
        termux_prefix="$raw_prefix"
    fi

    if [ -n "$termux_prefix" ] && [ -d "${termux_prefix}/bin" ]; then
        case ":${PATH:-}:" in
            *":${termux_prefix}/bin:"*) ;;
            *) export PATH="${termux_prefix}/bin${PATH:+:${PATH}}" ;;
        esac
    fi

    local target_home="${HOME:-}"
    if [ -z "$target_home" ] || [ "$target_home" = "/" ] || [ ! -d "$target_home" ] || [ ! -w "$target_home" ]; then
        if [ "$is_termux" -eq 1 ] && [ -d "/data/data/com.termux/files/home" ] && [ -w "/data/data/com.termux/files/home" ]; then
            target_home="/data/data/com.termux/files/home"
            export HOME="$target_home"
        else
            printf '[ERROR] HOME (%s) is not writable.\n' "${HOME:-unset}" >&2
            return 1
        fi
    fi

    if [ "$is_termux" -eq 1 ]; then
        local apk_release="${TERMUX_APP__APK_RELEASE:-${TERMUX_APK_RELEASE:-unknown}}"
        case "$apk_release" in
            *GOOGLE_PLAY*)
                printf '[ERROR] Termux ban Google Play da loi thoi! Hay cai Termux tu F-Droid hoac GitHub Releases.\n' >&2
                return 1
                ;;
        esac
    fi

    local is_root=0
    if command -v id >/dev/null 2>&1 && [ "$(id -u 2>/dev/null || printf '1')" = "0" ]; then
        is_root=1
    fi

    if [ "$skip_pkg" -eq 0 ] && [ "$is_termux" -eq 1 ] && [ "$is_root" -eq 0 ]; then
        local probe_py=""
        [ -x "${termux_prefix}/bin/python" ] && probe_py="${termux_prefix}/bin/python"
        if [ -n "$probe_py" ] && "$probe_py" -c 'import sys, ssl, zipfile; raise SystemExit(0 if sys.version_info >= (3, 10) else 1)' >/dev/null 2>&1 && command -v curl >/dev/null 2>&1; then
            printf '[OK] Moi truong Termux (python 3.10+, curl, openssl) da san sang.\n'
        elif command -v pkg >/dev/null 2>&1; then
            printf '[STEP] Cai dat python + curl + openssl...\n'
            pkg update -y </dev/null || true
            pkg install -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" python curl openssl </dev/null || true
        fi
    fi

    local python_bin=""
    if [ -n "$termux_prefix" ] && [ -x "${termux_prefix}/bin/python" ]; then
        python_bin="${termux_prefix}/bin/python"
    elif command -v python3 >/dev/null 2>&1; then
        python_bin="$(command -v python3)"
    elif command -v python >/dev/null 2>&1; then
        python_bin="$(command -v python)"
    else
        printf '[ERROR] Khong tim thay Python 3.10+.\n' >&2
        return 1
    fi

    if ! "$python_bin" -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 10) else 1)'; then
        printf '[ERROR] Yeu cau Python 3.10+.\n' >&2
        return 1
    fi

    if [ "$skip_storage" -eq 0 ] && [ "$is_root" -eq 0 ] && [ ! -d "$target_home/storage/shared" ] && command -v termux-setup-storage >/dev/null 2>&1; then
        printf '[STEP] Cap quyen bo nho Termux (bam Allow/Cho phep)...\n'
        termux-setup-storage || true
    fi

    local arch=""
    arch="$(uname -m 2>/dev/null || printf 'aarch64')"
    case "$arch" in
        arm64|aarch64) arch="aarch64" ;;
    esac

    local install_dir="${target_home}/.local/share/potato-rejoin"
    local shield_dir="${install_dir}/bin/${arch}"
    local loader_target="${install_dir}/potato-loader.pyz"
    local shield_target="${shield_dir}/_potato_shield.abi3.so"
    mkdir -p "$shield_dir" || { printf '[ERROR] Khong tao duoc thu muc %s\n' "$shield_dir" >&2; return 1; }

    local loader_tmp="${install_dir}/.potato-loader.pyz.tmp.$$"
    local shield_tmp="${shield_dir}/.shield.so.tmp.$$"

    if [ -n "$local_dir" ]; then
        [ -f "${local_dir}/potato-loader.pyz" ] || { printf '[ERROR] Missing %s/potato-loader.pyz\n' "$local_dir" >&2; return 1; }
        cp -f "${local_dir}/potato-loader.pyz" "$loader_tmp" || return 1
        if [ -f "${local_dir}/bin/${arch}/_potato_shield.abi3.so" ]; then
            cp -f "${local_dir}/bin/${arch}/_potato_shield.abi3.so" "$shield_tmp" || return 1
        else
            printf '[ERROR] Missing native shield %s/bin/%s/_potato_shield.abi3.so\n' "$local_dir" "$arch" >&2
            rm -f "$loader_tmp" 2>/dev/null || true
            return 1
        fi
    else
        raw_base="${raw_base%/}"
        if [ -z "$raw_base" ] && [ -n "$public_repo" ]; then
            raw_base="https://raw.githubusercontent.com/${public_repo}/refs/heads/${public_branch}"
        fi
        case "$raw_base" in
            http://*|https://*) ;;
            *)
                printf '[ERROR] Chua cau hinh repo phat hanh (POTATO_PUBLIC_REPO / --raw-base).\n' >&2
                return 1
                ;;
        esac

        local url_loader="${raw_base}/potato-loader.pyz"
        local url_shield="${raw_base}/bin/${arch}/_potato_shield.abi3.so"
        printf '[STEP] Dang tai Potato Loader & Shield (%s)...\n' "$arch"

        if command -v curl >/dev/null 2>&1; then
            curl -fsSL --connect-timeout 10 --max-time 60 "$url_loader" -o "$loader_tmp" || { rm -f "$loader_tmp"; printf '[ERROR] Tai that bai: %s\n' "$url_loader" >&2; return 1; }
            curl -fsSL --connect-timeout 10 --max-time 60 "$url_shield" -o "$shield_tmp" || { rm -f "$loader_tmp" "$shield_tmp"; printf '[ERROR] Tai that bai: %s\n' "$url_shield" >&2; return 1; }
        else
            "$python_bin" -c '
import shutil, sys, urllib.request
for url, dest in ((sys.argv[1], sys.argv[2]), (sys.argv[3], sys.argv[4])):
    with urllib.request.urlopen(url, timeout=60) as r, open(dest, "wb") as f:
        shutil.copyfileobj(r, f)
' "$url_loader" "$loader_tmp" "$url_shield" "$shield_tmp" || { rm -f "$loader_tmp" "$shield_tmp"; printf '[ERROR] Khong the tai loader/shield.\n' >&2; return 1; }
        fi
    fi

    if ! "$python_bin" -c 'import sys, zipfile; raise SystemExit(0 if zipfile.is_zipfile(sys.argv[1]) else 1)' "$loader_tmp"; then
        rm -f "$loader_tmp" "$shield_tmp" 2>/dev/null || true
        printf '[ERROR] File potato-loader.pyz khong hop le.\n' >&2
        return 1
    fi

    mv -f "$loader_tmp" "$loader_target" || return 1
    mv -f "$shield_tmp" "$shield_target" || return 1
    chmod 755 "$loader_target" "$shield_target" 2>/dev/null || true
    cp -f "$loader_target" "${target_home}/potato-loader.pyz" 2>/dev/null || true
    chmod 755 "${target_home}/potato-loader.pyz" 2>/dev/null || true

    local bin_dir=""
    if [ -n "$termux_prefix" ] && [ -d "${termux_prefix}/bin" ] && [ -w "${termux_prefix}/bin" ]; then
        bin_dir="${termux_prefix}/bin"
    else
        bin_dir="${target_home}/.local/bin"
        mkdir -p "$bin_dir" 2>/dev/null || true
    fi

    if [ -n "$bin_dir" ] && [ -d "$bin_dir" ]; then
        local cmd_name=""
        for cmd_name in ez shouko prj potato potato-rejoin; do
            local sub=""
            case "$cmd_name" in
                ez) sub="simple" ;;
                shouko) sub="shouko" ;;
                *) sub="" ;;
            esac
            local w_tmp="${bin_dir}/.${cmd_name}.tmp.$$"
            if [ -n "$sub" ]; then
                printf '#!/usr/bin/env sh\nexec "%s" "%s" %s "$@"\n' "$python_bin" "$loader_target" "$sub" > "$w_tmp"
            else
                printf '#!/usr/bin/env sh\nexec "%s" "%s" "$@"\n' "$python_bin" "$loader_target" > "$w_tmp"
            fi
            chmod 755 "$w_tmp" 2>/dev/null || true
            mv -f "$w_tmp" "${bin_dir}/${cmd_name}" 2>/dev/null || rm -f "$w_tmp" 2>/dev/null || true
        done
        printf '[OK] Da cai lenh nhanh: ez, shouko, prj, potato, potato-rejoin\n'
    fi

    local shortcuts_dir="${target_home}/.shortcuts"
    if mkdir -p "$shortcuts_dir" 2>/dev/null; then
        printf '#!/usr/bin/env sh\nexec "%s" "%s" simple "$@"\n' "$python_bin" "$loader_target" > "${shortcuts_dir}/PotatoRejoin.sh"
        chmod 755 "${shortcuts_dir}/PotatoRejoin.sh" 2>/dev/null || true
    fi

    printf '\n=== Cai Dat Potato Rejoin Hoan Tat! ===\n'
    printf '  ez             -> Menu don gian (khuyen dung)\n'
    printf '  shouko         -> Menu Shouko [1..20]\n'
    printf '  prj / potato   -> Menu day du\n'
    printf '  potato --license-info  -> Xem thong tin key ban quyen\n'
    printf '  potato --reset-key     -> Doi key ban quyen\n\n'

    if [ "$no_launch" -eq 0 ] && { [ -t 0 ] || [ -t 1 ]; }; then
        if ( : < /dev/tty ) 2>/dev/null; then
            if [ "$launch_shouko" -eq 1 ]; then
                "$python_bin" "$loader_target" shouko < /dev/tty
            else
                "$python_bin" "$loader_target" simple < /dev/tty
            fi
        fi
    fi

    return 0
}

_potato_commercial_setup "$@"
_POTATO_COMMERCIAL_RC=$?
unset -f _potato_commercial_setup 2>/dev/null || true
_POTATO_COMMERCIAL_SRC=""
if [ -n "${BASH_VERSION:-}" ]; then
    eval '_POTATO_COMMERCIAL_SRC="${BASH_SOURCE[0]:-}"'
fi
if [ -n "${BASH_VERSION:-}" ] && [ "$_POTATO_COMMERCIAL_SRC" = "$0" ]; then
    unset _POTATO_COMMERCIAL_SRC 2>/dev/null || true
    exit "$_POTATO_COMMERCIAL_RC"
fi
unset _POTATO_COMMERCIAL_SRC 2>/dev/null || true
return "$_POTATO_COMMERCIAL_RC" 2>/dev/null || exit "$_POTATO_COMMERCIAL_RC"
