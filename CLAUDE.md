# Disorder - Barber

A WoW: Forever addon: saved looks on the barber shop screen. Lua, no build step: the game loads this folder as
`Interface/AddOns/Disorder_Barber`. One of the Disorder family; its sibling `../disorder-itemmanager` has the fuller
docs on how we work (`docs/WORKING.md`), which apply here too.

## Read first

- `README.md`: what it does, for players. Keep it current when features change.
- `docs/NOTES.md`: the design and what the game does.
- `docs/TODO.md`: what's next and still open.

## Checks

Run from this folder after every change: `sh dev/check_globals.sh`, `lua dev/looks_check.lua`.
