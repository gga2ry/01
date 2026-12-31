#!/bin/bash
# Run from the project root after edits to the script.
set -eu
source_dir=/usr/share/fonts/opentype/noto
for font in SerifCJK-Bold SansCJK-Regular; do
    pyftsubset "$source_dir/Noto$font.ttc" --font-number=1 --text-file=/dev/stdin --unicodes="U+0020-007E,U+00B7,U+2010-2027,U+3000-300F" --output-file="fonts/$font.otf" < <(cat ./*.gd rooms/*.gd)
done
