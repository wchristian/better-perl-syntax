# Letters and digits as the delimiters of quotes, and the code that a rule for them could mistake for such quotes: methods,
# subs, labels, keys and file tests named like a quote operator, with a word behind them that has the same letter again later.
use strict;
use warnings;
no strict "refs";

our ( $point, $visible, $size, @list, %limit, $text );

# quotes
$text =~ m xabcx;
$text =~ m xa b"cxi and print "matched";
$text !~ m 0^\0?$|^(\0\0+?)\1+$0;
$text =~ s eaeie;
$text =~ s xa'bxc"dxg;
$text =~ tr xabxcdx;
$text =~ y zabzcdz;
my $quoted = q Xit's textX;
$quoted = qq zit's $text herez;
my @words = ( qw zone two'sz, q 1two1 );
my $regex = qr mit's textm;
print q Xit's textX, "\n" if $text eq q yit'sy;
print( q aba ), return_text( q cabc );
my %texts = ( one => q nit's an, two => [ q nit's twon ] );

# methods
$point->y if $visible && $point->is_visible;
$point->s and print "and" and die;
$point->q or die "for or against";
$point->m unless $visible or unless_visible();
my $sum = $point->y x 3 . "x" x 3;
$point
    ->y if $visible && $point->is_visible;
$point->
    y if $visible && $point->is_visible;
$point->
    s and print "and" and die;
print main->y if $visible && is_visible();
print main::->y if $visible && is_visible();
my $name = "y";
$point->$name if $visible && is_visible();

# subs with a package, and their definitions
sub y { 1 } sub s { 2 } sub m { 3 } sub q { "it's" }
main::y if $visible && is_visible();
main::s and print "and" and die;
main'q or print "for or against";
&y if $visible && is_visible();
&s and print "and" and die;
&{"y"} if $visible && is_visible();
my $code = \&y or die "for or against";
defined &m and print "and" and die;
sub tr
{ 1 }
sub is_visible { 1 }
sub unless_visible { 0 }
sub return_text { $_[0] }

# file tests
print "size" if -s _ and -s _ && 1 or -s "_";
$size = -s and print "size and size";
$size = -s or print "for or against";
$size = -s if $visible && is_visible();
$size = -s shift @list if @list && is_visible() && shift @list;
$size = -s STDIN if -t STDIN && "STDIN";
$size = -s __FILE__ if __FILE__;
$size = -s eq "e" || "eleven";

# keys
my %point = ( y => 1, s => 2, "m" => 3, q => 4 );
$size = $point{y} if $visible && is_visible();
$size = $point{s} and print "and" and die;
$size = $point{ y } x 3 . "x" x 3;
$size = $point->{y} if $visible && is_visible();
@list = @point{ "y", "s" } if $visible && is_visible();

# variables, globs and formats
our ( $y, $s, @s, %s, @y, %y, %m );
print $y if $visible && is_visible();
print $s and print "and" and die;
print @s if $visible && is_visible();
print %y if $visible && is_visible();
print $#y if $visible && is_visible();
print ${ s } if 0;
print $$y if $visible && is_visible();
*y = *s if $visible && is_visible();
*m = sub { 1 } if $visible && is_visible();
print "$y if $visible is_visible", '$y if i i';

# labels
y1: for (@list) { next y1 if $visible && is_visible() }

# words that end or start like an operator
my $my = 1 if is_visible();
print _s() if $visible && is_visible();
print s_() if $visible && is_visible();
print is_q() and print "and" and die;
sub _s { 1 }
sub s_ { 1 }
sub is_q { 1 }

# a replacement of several lines, which is colored as code, with loose letters in its text
$text =~ s/a/
    the point y if i am visible is s and that s an answer
    ( y in i or ii ), = s in some is
/;
print "still code";
