# The line after a picture line with fields, which start with @ or ^, holds their values and is code. The others are text.
format STDOUT_TOP =
Name       it's the "Size"
--------------------------
.

format STDOUT =
@<<<<<<<<< @>>>>> @##.## ^<<<<~~
$name,     "none", $size * 2, $rest # a comment
# a comment
it's only text
@*
{
    join( ', ', @names ),
}
.
my $after = 'string';

# without a name, the format belongs to STDOUT
format =
^<<<<<<<<~~
$text
it's only text
.
my %options = ( format => 1 );
