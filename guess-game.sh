#!/bin/bash


# GAMES_FILE="${GAMES_FILE:-$HOME/.guess-game-games.txt}"

usage() {
    echo "Usage: $0 NAME [easy|normal|hard]" >&2
}

if [[ $# -lt 1 || $# -gt 2 ]]; then
    usage
    exit 1
fi

name="${1,,}"

if [[ ! "$name" =~ ^[a-z0-9]{1,15}$ ]]; then
    echo "Error: the name should be 1 to 15 letters" >&2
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

if ! touch "$GAMES_FILE" 2>/dev/null; then
    echo "Error: cannot use the games file '$GAMES_FILE'" >&2
    exit 1
fi

show_header() {
    echo
    echo
    echo "GUESS THE NUMBER, Player-name: $name , Level: $level (1-$max)"
}

play_game() {
    local secret guess tries=0
    local start_epoch end_epoch start_text end_text seconds

    secret=$(( RANDOM % max + 1 ))
    start_epoch=$(date +%s)
    start_text=$(date '+%d-%m-%Y %H:%M:%S')

    echo "I am thinking of a number from 1 to $max. Type q to stop."

    while true; do
        read -r -p "Your guess: " guess || return

        if [[ "$guess" == "q" || "$guess" == "Q" ]]; then
            echo "Game stopped. Nothing was saved."
            return
        fi

        if [[ ! "$guess" =~ ^[0-9]{1,4}$ ]]; then
            echo "Please type a whole number, or q to stop."
            continue
        fi

        