#!/bin/bash

usage() {
    echo "Usage: $0 NAME [easy|normal|hard]" >&2
}

if [[ $# -lt 1 || $# -gt 2 ]]; then
    usage
    exit 1
fi

name="${1,,}"

if [[ ! "$name" =~ ^[a-z0-9]{1,15}$ ]]; then
    echo "Error: the name must be 1 to 15 letters or digits, got '$1'" >&2
    exit 1
fi

level="${2:-normal}"
level="${level,,}"

case "$level" in
    easy)   max=50 ;;
    normal) max=100 ;;
    hard)   max=1000 ;;
    *)
        echo "Error: unknown level '$2'" >&2
        usage
        exit 1
        ;;
esac

show_header() {
    echo
    echo "=== GUESS THE NUMBER · Player: $name · Level: $level (1-$max) ==="
}

show_header
