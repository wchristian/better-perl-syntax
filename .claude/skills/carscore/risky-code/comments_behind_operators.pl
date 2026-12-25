# Quote operators with a comment behind them and their delimiter on a later line, and the code that a rule for them could
# mistake for one: methods, subs, keys and variables named like an operator, with a comment behind them.
use strict;
use warnings;
no strict "refs";

our ( $point, $text, %point, $m, @m, %m, $q );

# regexes
$text =~ m # it's a comment
    {a"b}x;
$text =~ m # it's a comment
    /a"b/x;
$text =~ m # it's a comment

    # it's another comment
    (a"b)x;
$text =~ m # it's a comment
{
    it"s    # it's a comment in the regex
    \ text
}x;
my $regex = qr # it's a comment
    {a"b}x;
$regex = qr    # it's a comment
    [a"b]x;
$regex = qr # it's a comment
    !a"b!x;
$regex = qr # it's a comment
    <a"b>x;
if ( $text =~ m # it's a comment
    {a"b} ) { print "code" }

# a "#" directly behind the operator is the delimiter
$text =~ m#it's a regex#;
$regex = qr#it's a regex#x;
$text = q#it's a string#;

# the other operators
$text =~ s # it's a comment
    {a"b}{it's}x;
$text =~ tr # it's a comment
    {a"b}{'cd};
$text = q # it's a comment
    {it's a "string};
$text = qq # it's a comment
    {it's a "string with $text};
my @words = qw # it's a comment
    (it's a "string);
$text = qx # it's a comment
    {echo "it's"} if 0;

# methods
$point->m # it's a method
    (1);
$point->m # it's a method
    if $text;
$point->qr # it's a method
    ;
$point->
    m # it's a method
    ( 'text', "it's" );
$point
    ->m # it's a method
    ;

# subs
sub m # it's a sub
{ print 'text', "it's" }
sub qr # it's a sub
{
    return 'text' . "it's";
}
main::m # it's a call
    ( 'text', "it's" );
&m # it's a call
    ( 'text', "it's" );
&main::qr # it's a call
    ( 'text', "it's" );
my $code = \&m # it's a reference
    ;

# keys
%point = (
    "m" # it's a key
        => 1,
    x => $point{m} # it's a value
        / 2,
    y => $point{m}, # it's a value
);
print $point{m} # it's a value
    { x } if 0;

# variables
print $m # it's a variable
    / 2, 'text';
print @m # it's an array
    ;
print %m # it's a hash
    ;
print $#m # it's the last index
    ;
*m # it's a glob
    = sub { 'text' };

# a word that ends like an operator
print from_m() # it's a call
    . 'text';
sub from_m # it's a sub
{ 'text' }

print "still code", 'and a string';
