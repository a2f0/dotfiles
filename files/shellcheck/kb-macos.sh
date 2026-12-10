#!/bin/sh
set -eu

# Swap the Alt/Option and Super/Command keys on macOS using hidutil, so a PC
# keyboard's modifiers sit where a Mac layout puts them.
#
# Each pair of mappings swaps one side of the keyboard. The values are HID
# usage codes (page 0x7 shifted left 32 bits, plus the usage ID):
#   30064771298 (0x7000000E2) Left Alt     30064771299 (0x7000000E3) Left GUI
#   30064771302 (0x7000000E6) Right Alt    30064771303 (0x7000000E7) Right GUI
#
# The mapping lasts until reboot, so run this after plugging in a PC keyboard
# or after a reboot.

hidutil property --set '{
  "UserKeyMapping": [
    {
      "HIDKeyboardModifierMappingSrc": 30064771298,
      "HIDKeyboardModifierMappingDst": 30064771299
    },
    {
      "HIDKeyboardModifierMappingSrc": 30064771299,
      "HIDKeyboardModifierMappingDst": 30064771298
    },
    {
      "HIDKeyboardModifierMappingSrc": 30064771302,
      "HIDKeyboardModifierMappingDst": 30064771303
    },
    {
      "HIDKeyboardModifierMappingSrc": 30064771303,
      "HIDKeyboardModifierMappingDst": 30064771302
    }
  ]
}'
