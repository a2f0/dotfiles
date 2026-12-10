#!/bin/sh

# Configure the keyboard in a Linux X11 session.
#
# Sets key repeat to begin after 200 ms and repeat 100 times a second. If a
# Das Keyboard (Mac layout) is plugged in, also loads the
# Xmodmap-Das-Keyboard-Mac key map from this repository's files directory,
# which swaps the left Alt and Super keys so the modifiers sit where a PC
# layout puts them. Run it after starting X or plugging in the keyboard.

xset r rate 200 100

if lsusb | grep -q "Metadot Das Keyboard"; then
    echo "Das Keyboard detected, running xmodmap"
    script_path=$(realpath -- "$0") || exit 1
    xmodmap "$(dirname -- "$script_path")/../Xmodmap-Das-Keyboard-Mac"
else
    echo "Das Keyboard not found, skipping xmodmap"
fi
