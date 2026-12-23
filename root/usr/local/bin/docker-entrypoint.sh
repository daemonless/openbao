#!/bin/sh
# FreeBSD-native compatibility shim matching upstream openbao-helm invocations.
set -e

# Prevent secret-bearing core dumps.
ulimit -c 0

BAO_CONFIG_DIR="${BAO_CONFIG_DIR:-/openbao/config}"

if [ -n "${BAO_LOCAL_CONFIG:-}" ] && [ -w "$BAO_CONFIG_DIR" ]; then
    printf '%s\n' "$BAO_LOCAL_CONFIG" > "$BAO_CONFIG_DIR/local.json"
fi

if [ "$#" -gt 0 ]; then
    case "$1" in
        -*)
            set -- /usr/local/bin/bao "$@"
            ;;
        server)
            shift
            has_config=0
            has_dev=0
            for arg in "$@"; do
                case "$arg" in
                    -config=*|-config) has_config=1 ;;
                    -dev|-dev=*) has_dev=1 ;;
                esac
            done
            if [ "$has_dev" = "1" ]; then
                set -- /usr/local/bin/bao server \
                    -dev-listen-address="${BAO_DEV_LISTEN_ADDRESS:-0.0.0.0:8200}" "$@"
            elif [ "$has_config" = "1" ]; then
                set -- /usr/local/bin/bao server "$@"
            else
                set -- /usr/local/bin/bao server -config="$BAO_CONFIG_DIR" "$@"
            fi
            ;;
        proxy|agent|version)
            set -- /usr/local/bin/bao "$@"
            ;;
        bao)
            shift
            set -- /usr/local/bin/bao "$@"
            ;;
        vault)
            shift
            set -- /usr/local/bin/bao "$@"
            ;;
    esac
fi

if [ "$1" = "/usr/local/bin/bao" ] || [ "$1" = "bao" ]; then
    if [ "$(id -u)" = "0" ] && [ -z "${SKIP_CHOWN:-}" ]; then
        for d in /openbao/config /openbao/data /openbao/audit /openbao/file /openbao/logs; do
            if [ -d "$d" ] && [ -w "$d" ]; then
                chown -R bsd:bsd "$d" 2>/dev/null || true
            fi
        done
    fi

    if [ "$(id -u)" = "0" ] && [ -z "${BAO_SKIP_DROP_ROOT:-}" ]; then
        case "${HOME:-/}" in
            /|/root) export HOME=/home/openbao ;;
        esac
        exec dsu bsd "$@"
    fi
fi

exec "$@"
