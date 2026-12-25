#!/bin/bash
# Makes the masks for compare-with-masks.js from what perl reads in each file of corpus-list.txt: builds the patched
# perl if it is missing or older than its patch, lets it log the files that changed since their last log, and turns the
# logs into masks. It then has perl read the files without a mask once more, with stand-ins for the modules they lack
# (StandIns.pm), and makes the masks that are still missing from what PPI reads.
# Writes the masks to "masks" in the current folder, and a line per file to masks.txt: "ok", "ok with stand-ins", "PPI"
# or "PPI has no mask", and the file.
# Usage, in Cygwin: make-masks.sh <folder for the patched perl and its logs> <git checkout of perl5 to build it from>
set -e
skill=$(cd "$(dirname "$0")" && pwd)
ppi_masks=/cygdrive/d/cpan/perl-syntax-caravan-work/tools/ppi-masks.pl

main() {
  if ! [ -e "$1/perl.exe" ] || [ "$skill/token-log.patch" -nt "$1/perl.exe" ]; then
    bash "$skill/build-token-perl.sh" "$1" "$2"
  fi
  perl=$(cd "$1" && pwd)
  rm -rf masks parts ppi-masks
  mkdir masks parts ppi-masks

  perl_masks "$skill/corpus-list.txt" "$perl/logs" > first.txt
  files_without_mask first.txt > unread.txt
  perl_masks unread.txt "$perl/logs-with-stand-ins" -StandIns > second.txt
  files_without_mask second.txt > unreadable.txt
  perl "$ppi_masks" ppi-masks < unreadable.txt

  {
    grep "^ok	" first.txt
    grep "^ok	" second.txt | sed "s/^ok/ok with stand-ins/"
    perl "$skill/ppi-to-perl-masks.pl" ppi-masks masks < unreadable.txt
  } > masks.txt
  rm -r parts ppi-masks first.txt second.txt unread.txt unreadable.txt
}

# Logs what perl reads in the files of a list, makes their masks, and prints the lines of perl-masks.pl.
perl_masks() {
  pwsh -NoProfile -File "$(cygpath -w "$skill/token-logs.ps1")" \
    "$(cygpath -w "$perl/perl.exe")" "$(cygpath -w "$1")" "$(cygpath -w "$2")" $3 >&2
  split -n l/16 "$1" parts/part
  for part in parts/part??; do perl "$skill/perl-masks.pl" "$2" masks < "$part" > "$part.result" & done
  wait
  cat parts/*.result
  rm parts/*
}

files_without_mask() { grep -v "^ok	" "$1" | cut -f2; }

main "$@"
