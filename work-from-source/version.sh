#!/bin/sh
# Two small functions that setup.sh and update.sh both use, kept here so the order of
# versions is worked out in one place. It is read with a dot (. version.sh), not run.
# The first dotted version number in a file, such as 0.2.0 (nothing if there is none).
kit_version() {
  awk '{ for (i = 1; i <= NF; i++) { t = $i; sub(/[,;.]+$/, "", t); if (t ~ /^[0-9]+(\.[0-9]+)+$/) { print t; exit } } }' "$1" 2>/dev/null
}
# Prints newer when $1 is a higher version than $2, comparing each dotted part as a number.
version_order() {
  awk -v a="$1" -v b="$2" 'BEGIN {
    na = split(a, x, "."); nb = split(b, y, "."); n = (na > nb) ? na : nb
    for (i = 1; i <= n; i++) { p = x[i] + 0; q = y[i] + 0
      if (p > q) { print "newer"; exit } if (p < q) { print "older"; exit } }
    print "same" }'
}
