# Guess the Number: Weekend Edition

A Bash guessing game with three difficulty levels, a saved game history, a leaderboard and the option to delete your own history.

## How to start

```bash
./guess-game.sh NAME [easy|normal|hard]
```

- `NAME` is 1 to 15 letters or digits (not case-sensitive).
- The level is optional and not case-sensitive. The default is `normal`.
- An unknown level, a bad name or more than two arguments prints the usage message and exits with status 1.

Example: `./guess-game.sh abega hard`

## Screenshots

![leaderboard with levels](<assets/img/Pasted image.png>)
![image 2 with game on](<assets/img/Screenshot From 2026-12-07 15-30-38.png>)

## Levels

| Level  | Range  |
|--------|--------|
| easy   | 1-50   |
| normal | 1-100  |
| hard   | 1-1000 |

## Menu

1. **Play**: guess the secret number. Type `q` to stop (nothing is saved). A finished game is saved and compared with your personal best on the same level.
2. **My history**: all your games with their level, tries and time, plus a summary across all levels.
3. **Leaderboard**: top 5 for the current level, one best game per player (fewest tries first, then fastest).
4. **Delete my history**: asks `y/n`, then removes only your lines and says how many games were deleted.
5. **Quit**

## Games file

Games are saved in `~/.guess-game-games.txt`. Set the `GAMES_FILE` variable to use another file.

A line is valid only if it has exactly 6 fields, a level of easy, normal or hard, and whole numbers for tries and seconds. Damaged lines are skipped everywhere, and the menu shows a warning with how many were skipped. They are never changed, except by "Delete my history".

## Author

Ntein Praises, full stack developer
