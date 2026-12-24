#!/bin/bash
# Builds the perl that writes token logs: Cygwin's perl 5.32.1 with token-log.patch applied to its lexer. It only
# compiles perl's core, against the headers and settings of the installed perl, so that the installed modules work
# with it. The installed perl isn't changed: perl.exe loads the cygperl5_32.dll that is next to it.
# Usage, in Cygwin, with gcc-g++ and patch installed: build-token-perl.sh <build folder> <git checkout of perl5>
# The build folder then has perl.exe and cygperl5_32.dll, and perl's sources and objects in src.
set -e
skill=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$1/src"
build=$(cd "$1" && pwd)
checkout=$2
perl=/usr/bin/perl
version=$($perl -MConfig -e 'print $Config{version}')
[ "$version" = 5.32.1 ] || { echo "The patch is for perl 5.32.1, but Cygwin has $version." >&2; exit 1; }
core=$($perl -MConfig -e 'print "$Config{archlibexp}/CORE"')
library=$($perl -MConfig -e 'print $Config{privlibexp}')

cd "$build/src"
git -c safe.directory='*' -C "$checkout" archive "v$version" | tar x --wildcards --no-wildcards-match-slash \
  '*.c' '*.h' '*.inc' '*.act' '*.tab' cygwin/cygwin.c ext/DynaLoader/dl_dlopen.xs ext/DynaLoader/dlutils.c
patch --binary -p1 < "$skill/token-log.patch"
cp "$core"/*.h .
cp cygwin/cygwin.c .
$perl "$library/ExtUtils/xsubpp" -typemap "$library/ExtUtils/typemap" ext/DynaLoader/dl_dlopen.xs > DynaLoader.c

flags="$($perl -MConfig -e 'print $Config{ccflags}') -O2 -w -I."
files="av scope op doop doio dump gv hv mg reentr mro_core perl perly pp pp_hot pp_ctl pp_sys regcomp regexec utf8 sv
  taint toke util deb run universal pad globals keywords perlio perlapi numeric mathoms locale pp_pack pp_sort caretx
  dquote time64 cygwin"
printf '%s\n' $files | xargs -P "$(nproc)" -I{} gcc -c -DPERL_CORE $flags {}.c -o {}.o
dynaloader=$($perl -MDynaLoader -e 'print $DynaLoader::VERSION')
gcc -c $flags -Iext/DynaLoader "-DVERSION=\"$dynaloader\"" "-DXS_VERSION=\"$dynaloader\"" DynaLoader.c -o DynaLoader.o
g++ -shared -o ../cygperl5_32.dll -Wl,--enable-auto-import -Wl,--export-all-symbols -Wl,--enable-auto-image-base \
  -fstack-protector-strong $(printf '%s.o ' $files) DynaLoader.o -lpthread -ldl -lcrypt
cp $perl.exe ../perl.exe
