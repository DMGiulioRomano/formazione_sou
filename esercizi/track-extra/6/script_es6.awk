#!/usr/bin/awk -f
BEGIN { FS = "," }
/(^|,)banana(,|$)/ {print $3}
