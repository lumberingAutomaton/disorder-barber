#!/bin/sh
# Fail if any addon file reads or writes a global that isn't a known WoW API, Lua library or the addon's own.
# Catches a local declared below the function that uses it. Usage: sh dev/check_globals.sh (from the addon folder).
# Add new legitimate names to ALLOWED.
ALLOWED="ipairs print table math strtrim
CreateFrame hooksecurefunc C_BarberShop C_GameRules C_Timer BarberShopFrame UIErrorsFrame Disorder_BarberDB"
status=0
for f in *.lua; do
	luac -p "$f" || { status=1; continue; }
	for name in $(luac -p -l "$f" | grep -E '(GET|SET)TABUP.*_ENV' | grep -oE '"[A-Za-z_][A-Za-z_0-9]*"' | tr -d '"' | sort -u); do
		case " $(echo $ALLOWED) " in
			*" $name "*) ;;
			*) echo "$f: unexpected global '$name'"; status=1 ;;
		esac
	done
done
[ $status -eq 0 ] && echo "globals OK"
exit $status
