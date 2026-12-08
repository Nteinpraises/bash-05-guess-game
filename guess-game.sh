#!/bin/bash

GAMES_FILE="${GAMES_FILE:-$HOME/.guess-game-games.txt}"

# Print the usage message on stderr
usage() {
    echo "Usage: $0 NAME [easy|normal|hard]" >&2
}

if [[ $# -lt 1 || $# -gt 2 ]]; then
    usage
    exit 1
fi

# --- Check the player name: 1 to 15 letters or digits, stored in lowercase
name="${1,,}"

if [[ ! "$name" =~ ^[a-z0-9]{1,15}$ ]]; then
    echo "Error: the name must be 1 to 15 letters or digits, got '$1'" >&2
    exit 1
fi

# Choose the level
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

# games file exists 
if ! touch "$GAMES_FILE" 2>/dev/null; then
    echo "Error: cannot use the games file '$GAMES_FILE'" >&2
    exit 1
fi


CLEAN_FILE=$(mktemp)
trap 'rm -f "$CLEAN_FILE"' EXIT
bad_lines=0

refresh_clean_copy() {
    : > "$CLEAN_FILE"
    bad_lines=$(awk -F'|' -v clean="$CLEAN_FILE" '
        NF == 6 && $1 != "" &&
        ($2 == "easy" || $2 == "normal" || $2 == "hard") &&
        $5 ~ /^[0-9]+$/ && $6 ~ /^[0-9]+$/ { print > clean; next }
        { bad++ }
        END { print bad + 0 }
    ' "$GAMES_FILE")
}

# Print the menu title 
show_header() {
    echo
    echo "=== GUESS THE NUMBER · Player: $name · Level: $level (1-$max) ==="
}

report_personal_best() {
    local tries="$1" best
    best=$(awk -F'|' -v p="$name" -v l="$level" '
        $1 == p && $2 == l && (!seen || $5 + 0 < best) { best = $5 + 0; seen = 1 }
        END { if (seen) print best }
    ' "$CLEAN_FILE")

    if [[ -z "$best" ]]; then
        echo "This is your first $level game."
    elif (( tries < best )); then
        echo "New personal best on $level!"
    else
        echo "Your personal best on $level is $best tries."
    fi
}

# Play one game: check every guess, then save the finished game
play_game() {
    local secret guess tries=0
    local start_epoch end_epoch start_text end_text seconds

    secret=$(( RANDOM % max + 1 ))
    start_epoch=$(date +%s)
    start_text=$(date '+%Y-%m-%d %H:%M:%S')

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

        guess=$(( 10#$guess ))

        if (( guess < 1 || guess > max )); then
            echo "Your guess must be between 1 and $max."
            continue
        fi

        (( tries++ ))

        if (( guess < secret )); then
            echo "Too low."
        elif (( guess > secret )); then
            echo "Too high."
        else
            break
        fi
    done

    end_epoch=$(date +%s)
    end_text=$(date '+%Y-%m-%d %H:%M:%S')
    seconds=$(( end_epoch - start_epoch ))

    echo "Correct! The number was $secret. You tried $tries times ($seconds seconds)."
    report_personal_best "$tries"

    echo "$name|$level|$start_text|$end_text|$tries|$seconds" >> "$GAMES_FILE"
}

# Show all the player's games 
show_history() {
    local count
    count=$(awk -F'|' -v p="$name" '$1 == p { n++ } END { print n + 0 }' "$CLEAN_FILE")

    if (( count == 0 )); then
        echo "No games yet."
        return
    fi

    echo "History for $name"
    printf "%-3s %-19s %-7s %5s %9s\n" "#" "STARTED" "LEVEL" "TRIES" "TIME"
    awk -F'|' -v p="$name" '
        $1 == p {
            n++
            sum += $5
            time = sprintf("%dm%02ds", int($6 / 60), $6 % 60)
            printf "%-3d %-19s %-7s %5d %9s\n", n, $3, $2, $5, time
        }
        END {
            printf "Games: %d (all levels) · Average: %d tries\n", n, int(sum / n)
        }
    ' "$CLEAN_FILE"
}

# Show the top 5 of the current level
show_leaderboard() {
    local rows
    rows=$(awk -F'|' -v l="$level" '$2 == l { print $1 "|" ($5 + 0) "|" ($6 + 0) "|" substr($3, 1, 10) }' "$CLEAN_FILE" \
        | LC_ALL=C sort -t'|' -k1,1 -k2,2n -k3,3n \
        | awk -F'|' '$1 != last { print; last = $1 }' \
        | LC_ALL=C sort -t'|' -k2,2n -k3,3n -k1,1 \
        | head -5)

    if [[ -z "$rows" ]]; then
        echo "No $level games played yet."
        return
    fi

    echo "Leaderboard · $level · best game per player"
    printf "%-4s %-15s %5s %9s  %s\n" "#" "PLAYER" "TRIES" "TIME" "DATE"
    awk -F'|' '{
        time = sprintf("%dm%02ds", int($3 / 60), $3 % 60)
        printf "%-4d %-15s %5d %9s  %s\n", NR, $1, $2, time, $4
    }' <<< "$rows"
}

# Delete this player's lines 
delete_history() {
    local answer count tmp

    # Count every line of this player
    count=$(awk -F'|' -v p="$name" '$1 == p { n++ } END { print n + 0 }' "$GAMES_FILE")

    read -r -p "Delete all your games ($count)? (y/n): " answer || return

    case "${answer,,}" in
        y|yes)
            tmp=$(mktemp)
            
            awk -F'|' -v p="$name" '$1 != p' "$GAMES_FILE" > "$tmp"
            mv "$tmp" "$GAMES_FILE"
            echo "Deleted $count game(s)."
            ;;
        n|no)
            echo "Nothing deleted."
            ;;
        *)
            echo "Please answer y or n. Nothing deleted."
            ;;
    esac
}

# Menu loop
while true; do
    refresh_clean_copy
    show_header

    if (( bad_lines > 0 )); then
        echo "Warning: $bad_lines damaged line(s) in the games file were skipped."
    fi

    echo "1) Play"
    echo "2) My history"
    echo "3) Leaderboard"
    echo "4) Delete my history"
    echo "5) Quit"
    read -r -p "Choose: " choice || break

    case "$choice" in
        1) play_game ;;
        2) show_history ;;
        3) show_leaderboard ;;
        4) delete_history ;;
        5) echo "Thank you, $name!"; break ;;
        *) echo "Please choose 1, 2, 3, 4 or 5." ;;
    esac
done
