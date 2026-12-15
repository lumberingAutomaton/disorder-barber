# Disorder - Barber: notes

## Agreed (user, 2026-12-15)

Version 1: a list on the barber screen; save by name, hover to preview, click to choose, rename, delete. Shared between
characters, listed by race. Blizzard's Accept does the paying. Anything that can't be set is named in one line. Druid
forms, mounts and other models are left out.

## How it works

- `Looks.lua`: reads, puts on and saves looks. The save is `Disorder_BarberDB.looks`: name, race, hd, sex and
  `{ id, choice, name }` per option.
- HD and non-HD models have separate options with separate IDs (human saves, 2026-12-15: 5 options against 9), so
  looks carry `hd` and each mode has a tab (the user's idea, 2026-12-15). A tab clicks Blizzard's SDToggleButton.
  The setting looks account-wide (`AccountHasSDEnabled`) and immediate; Cancel probably doesn't undo it.
- `Panel.lua`: the list. Shown when Blizzard's body type buttons are, which is when the character itself is on screen.
- A preview really chooses the look (`SetCustomizationChoice`) and puts the old one back after. Blizzard's
  `PreviewCustomizationChoice` is untested for several options at once and can't change body type.
- One choice can force others to change, so options are set in passes until nothing moves.
- `ineligibleChoice` doesn't stop a choice: Blizzard's menu only blocks `isLocked` ones.
- A body type change loads a model, and options may be reset after it. For 2 seconds the look is put on again whenever
  `BARBER_SHOP_FORCE_CUSTOMIZATIONS_UPDATE` fires. Assumed from Blizzard's code, not seen in game.
- The player's own changes, seen by hooks on BarberShopFrame's methods, cancel a look still being put on.
- UIParent, and so chat, should be hidden on this screen: messages go to UIErrorsFrame, which Blizzard moves onto it.
  "Couldn't set" goes to chat too.

Blizzard's source: Gethe/wow-ui-source, branch `forever`: Blizzard_BarbershopUI/Mainline,
Blizzard_CharacterCustomize/Camelot, Blizzard_CustomizationUI. Its barber screen has no cost display.
