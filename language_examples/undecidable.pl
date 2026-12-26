# Code that Perl parses differently depending on things a highlighter can't see, such as a sub's
# prototype or the modifiers at the end of a regex. Each line shows the reading the grammar
# picks, with the reason above it. A change that flips one of them should be a deliberate one.

# A lowercase word is a sub that takes arguments, so a "/" behind it starts a regex. Under
# strict, a word before "/" has to be a declared sub, and Perl reads those this way, unless the
# sub has an empty prototype.
whatever / 25 ; # / ; die "this dies!";
my @parts = split / /, $line;

# An uppercase word is a constant, so a "/" behind it divides.
my $per_minute = SECONDS / 60 / 2;

# Builtins that take no arguments are values, so a "/" behind them divides.
my $minutes = time / 60 / 2;

# A "*" or "&" right before a word or sigil is a typeglob or sub call after a lowercase word,
# while one with a space behind it is an operator. Perl reads both as arguments behind a
# declared sub, but nobody writes "count * 2" meaning count(*2).
open_with *STDIN; call_with &$code;
my $double = count * 2; my $both = flags & 2;

# A "<<" right before a word or quote starts a heredoc, while one with a space behind it is a
# shift. Behind a declared sub, Perl refuses the shift.
show_text <<END;
a heredoc
END

my $shifted = count << 2;

# A "/" alone at the start of a line is decided by how the line before it ends.
my $ratio = $width
  / $height / 2;

my ($name) = $line =~
  /(\w+)/;

# A second part of s/// that goes over several lines is code, because nearly all of them
# have /e, which is only visible at the end.
$text =~ s{(\w+)}{
    $map{$1} // "?"
}ge;

# Without /e it is text, but is mostly colored as code anyway. This can't be fixed, because a
# TextMate grammar sees only one line at a time, so the modifiers on a later line are unknown.
$text =~ s{(\w+)}{
    plain text
}g;

# From a line on that starts with three words in a row that aren't Perl's own, it is text, because
# in code, these would have to be calls of three subs without brackets or commas.
$text =~ s{(\w+)}{
    <b>
    it isn't code, so "don't look for $1 in it
    if it's {text}
}g;

$text =~ s/(\w+)/the text isn't "code
    if it's $1 \/ $2/;

$text =~ s{(\w+)}{
    one two three
}e;

$text =~ s/(\w+)/
    return uc $1 if $1; "it's code" . throw new Error
/e;

# " #" in a regex over several lines starts a comment, because nearly all of them have /x.
my $number = qr{
    ( \d+ )    # some digits
}x;

# "s", "m", "tr" and "y" alone at the end of a line are operators, with their delimiters on
# the next line.
$text =~ s
  {a}{b}g;

# The old package separator "'" counts after any name but perl's own keywords, as in eq'a' or
# lc'ABC'. Perl reads it the same way, until "use v5.42" turns the separator off, and foo'bar'
# becomes a call with a string. That is recognized by the quotes on the rest of the line, which
# only pair up when the first one starts a string.
print Foo'bar(), foo'bar(), lc'ABC', foo'bar', Foo'bar';
foo'hello world'; foo'hello, "world"', 'text' if $x; foo'it\'s text' . 'text';
opendir(foo'bar, 'text'); foo'bar $x, "it's"; foo'bar $x; # it's a comment
foo'text #5'; foo'hello world'; # it's a comment

# When no other quote is on the line, it only starts a string when the rest of the line is plain
# words, because a separator can stand there as well. Contractions like don't never start one,
# because text that is colored as code has them.
foo'hello there
  world';

foo'bar
  if $x;

don't look here
  if $x;

isn't $got, 1;

# "-word" is a string in "use" lines only. Elsewhere it may be a call of a declared sub, which
# Perl reads as -word(), so the "-" stays a minus there.
use Mojo::Base -strict, -signatures;
my $negated = -foo;

# In s, m, tr and y over several lines, "," ":" and ";" are delimiters only right after "=~"
# or "!~", or at the start of a line, because a wrong guess runs on through the file.
$text =~ s,a,
uc $&,ge;
print_point( $x, y );
print "still code";

# Moose keywords are keywords only at the start of a line and with their typical arguments,
# because subs and hash keys often have the same names.
has name => ( is => "ro" );
before($time);

# A letter or digit is a delimiter only behind an operator, an opening bracket, a ";" or a word
# that takes a value, but not at the start of a line, because code hardly ever starts with such a
# quote, while text that is colored as code can start with one of these words.
$text =~ m xa'bx;
y if i am here;
