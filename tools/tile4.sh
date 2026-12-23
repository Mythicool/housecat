#!/usr/bin/env bash
# Puts four sheets of t_shots into one picture: tools/tile4.sh <folder> <name> <hour> <hour> <hour> <hour>
cd "$1" && magick "$2_$3.jpg" "$2_$4.jpg" +append _a.jpg && magick "$2_$5.jpg" "$2_$6.jpg" +append _b.jpg && magick _a.jpg _b.jpg -append -quality 88 "$2_all.jpg"; rm -f _a.jpg _b.jpg
