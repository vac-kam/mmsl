#!/bin/bash
# wofi-like app launcher: fuzzy pick an .app with choose-gui and start it.
# Look: choose's flags below (font, size, rows, width %, selection color, prompt; see `choose -h`).
names=()
paths=()
while IFS=$'\t' read -r name path; do
    names+=("$name")
    paths+=("$path")
done < <(
    find /Applications /Applications/Utilities "/Applications/Nix Apps" \
        /System/Applications /System/Applications/Utilities \
        "$HOME/Applications" "$HOME/Applications/Home Manager Apps" \
        -maxdepth 1 -name '*.app' 2>/dev/null |
        while read -r path; do
            name=${path##*/}
            printf '%s\t%s\n' "${name%.app}" "$path"
        done |
        sort -f -t $'\t' -k1,1 -u
)
[ ${#names[@]} -gt 0 ] || exit 0

index=$(
    printf '%s\n' "${names[@]}" |
        /run/current-system/sw/bin/choose -i -a -u -n 10 -w 30 -s 18 \
            -f "JetBrainsMono Nerd Font" -b 444444 -p "Launch"
) || exit 0
[[ $index =~ ^[0-9]+$ ]] || exit 0

# -n: always start the app, instead of only focusing it when it's already running
open -n "${paths[$index]}"
