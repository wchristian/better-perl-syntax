#!/bin/bash
# Makes the masks for compare-with-masks.js from what perl reads in each file of corpus-list.txt: builds the patched
# perl if it is missing or older than its patch, lets it log the files that changed since their last log, and turns the
# logs into masks. Writes them to "masks" in the current folder, and to masks.txt "ok" or the reason why a file has none.
# Usage, in Cygwin: make-masks.sh <folder for the patched perl and its logs> <git checkout of perl5 to build it from>
set -e
skill=$(cd "$(dirname "$0")" && pwd)
if ! [ -e "$1/perl.exe" ] || [ "$skill/token-log.patch" -nt "$1/perl.exe" ]; then
  bash "$skill/build-token-perl.sh" "$1" "$2"
fi
perl=$(cd "$1" && pwd)
pwsh -NoProfile -File "$(cygpath -w "$skill/token-logs.ps1")" \
  "$(cygpath -w "$perl/perl.exe")" "$(cygpath -w "$skill/corpus-list.txt")" "$(cygpath -w "$perl/logs")"

rm -rf masks parts
mkdir masks parts
split -n l/16 "$skill/corpus-list.txt" parts/part
for part in parts/part*; do perl "$skill/perl-masks.pl" "$perl/logs" masks < "$part" > "$part.result" & done
wait
cat parts/*.result > masks.txt
rm -r parts
