# Disorder - Barber

A World of Warcraft: Forever addon that saves looks at the barber shop, so you can go back to one with a click.

## Installing

Put this folder in the game's `Interface/AddOns` as `Disorder_Barber`. It's listed under **Disorder** in the addon
list.

## Using it

Sit in a barber's chair. **Saved Looks** is on the left of the screen.

- **HD and Non-HD tabs:** the two kinds of model have different options, so each has its own looks. Picking a tab
  switches the game's High-Definition Models setting, the same as the checkbox on the right.
- **Save:** type a name at the bottom and click Save. It saves the look you have chosen on screen, paid for or not.
- **Point at a look** to see it on your character. Move away and yours comes back.
- **Click a look** to choose it, then click the barber shop's own Accept to keep it.
- **Rename** and **Delete** are on each line.

Looks are shared by all your characters, and each character sees the ones saved on its own race. The body type is part
of the look. If part of a look can't be set, a message names it.

Druid forms, mounts and other models aren't covered.

## Working on it

`docs/NOTES.md` has the design, `docs/TODO.md` what's next. There's no build step. After a change:

```sh
sh dev/check_globals.sh
lua dev/looks_check.lua
```
