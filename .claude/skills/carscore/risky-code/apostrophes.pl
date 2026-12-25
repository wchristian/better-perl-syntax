# The old package separator "'" behind lowercase names, and the code that a rule for it could mistake for such names: strings
# directly behind keywords, builtins and operators.
use strict;
use warnings;
use feature qw( say state fc evalbytes current_sub );
no strict "refs";

our ( $x, @list, %h );
my $dir = "";

# names in a package
package lower'case;
sub name { "it's" }
sub getcwd'PARENT { "it's" }
package main;
opendir( getcwd'PARENT, $dir );
print lower'case'name(), "a string's end";
print lower'case'name . 'string';
my $code = \&lower'case'name;
lower'case'name( 'string', "it's" );
lower'case->can('name');
print lower'case::name('string');
push @getcwd'list, 'string';
print getcwd'a::b('string') if 0;
sub main'don't { 'string' }
don't();
don't('string');
print don't 'string';

# the separator with other quotes behind it, which could look like a call with a string, as in greet'some text' under "use v5.42"
opendir( getcwd'PARENT, 'string' );
opendir( getcwd'PARENT, "it's" ); # it's a comment
print don't $x, 'string', "it's";
print don't $x =~ /'/, 'string';
print don't $x =~ /'/;
print don't $x; # it's a comment
print getcwd'PARENT "string" # the 'string', here
    . 'string';
print getcwd'PARENT
    . 'string';
print getcwd'PARENT if defined
    $x;
print don't lc 'STRING',
    'string';

# strings behind operators
print "same" if $x eq'a' or $x ne'b' and $x lt'c' && $x gt'd';
print "same" if $x le'a' || $x ge'b' || $x cmp'c' xor $x eq'd';
print "same" if not'a' or 'b'x'3' or 'b'eq'b';
print 'a'x'3', 'b'.'c', 'b'lt'c';

# strings behind keywords
sub value { return'string' }
print'string', "it's";
print STDERR 'string';
say'string';
printf'%s string', 'it';
die'string' if'string' eq 'it';
warn'string' unless'string' ne 'it';
print'string' while'string' eq 'it';
print'string' until'string';
print'string' for'string', 'it';
print'string' foreach'string', 'it';
if ($x) { } elsif ('string') { }
do'file.pl';
require'strict.pm';
eval'string';
exit'0' if 0;
local $_ = 'string';
exec'string' if 0;

# strings behind builtins
$x = join',', 'a', 'b';
$x = length'string';
$x = lc'STRING' . uc'string' . lcfirst'STRING' . ucfirst'string' . fc'string';
@list = split',', 'a,b';
@list = split' ', 'a b';
@list = sort'b', 'a';
@list = reverse'b', 'a';
@list = map'string', 'a', 'b';
@list = grep'string', 'a', 'b';
@list = unpack'A1', 'string';
$x = pack'A1', 'string';
$x = sprintf'%s', 'string';
$x = ord'a';
$x = chr'65';
$x = hex'ff';
$x = oct'755';
$x = int'5' + abs'5' + sqrt'4';
$x = quotemeta'a.b';
$x = defined'a';
$x = ref'a';
$x = index'string', 'r';
$x = substr'string', 1;
$x = scalar'string';
$x = bless{}, 'string';
@list = glob'*.c';
@list = stat'file';
@list = lstat'file';
$x = readlink'file';
$x = crypt'a', 'bc' if 0;
unlink'file' if 0;
mkdir'dir' if 0;
rmdir'dir' if 0;
chdir'dir' if 0;
rename'a', 'b' if 0;
opendir D, 'dir';
$x = -e'file' || -d'dir' || -f'file' && -s'file';
$x = -t'STDIN';
$x = system'string' if 0;
$x = sleep'1' if 0;
$x = evalbytes'1';

# quote operators with "'" as their delimiter
$x = q'string' . qq'string';
@list = qw'a string';
$x =~ m'string';
$x =~ s'string'text';
$x =~ tr'a'b';
$x =~ y'a'b';
$x = qr'string';
$x = qx'string' if 0;

# keywords with their package
$x = CORE::lc'STRING';
CORE::print'string';
$x = CORE::join'a', 'string', 'b';

# variables, keys, numbers and brackets
$x = "string"; $h{'x'}='string'; $h{x}{'y'}='string';
$x = $h{lc'X'} . 'string';
$x = ( 1 )x'3' . 'string';
$x = [ 'a','b' ]->[ 0 ].'string';
print"$x's string", 'it';
print "$h{x}'s string", 'it';
print STDOUT 'string', 'it';

# a replacement of several lines, which is colored as code, with apostrophes in its text
$x =~ s/a/
    it isn't there, don't look
/;
print 'still a string', "still code";
