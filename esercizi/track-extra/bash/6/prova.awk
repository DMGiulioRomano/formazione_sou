#!/usr/bin/awk -f
BEGIN { print "--- frutta ---" }
{ print NR, $0 }
END { print "record:", NR }
