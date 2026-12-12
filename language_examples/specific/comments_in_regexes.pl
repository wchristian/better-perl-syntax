# Regexes with several lines nearly always have an /x, so " #" starts a comment in them.
my $number = qr{
    ^ ( \d+ )    # some digits, isn't it?
    [ #]         # a space or a "#", which is no comment in the class
    \# $         # also no comment: \#
    # a whole line / with a slash
    (?: x {2}    # two of them )
    )
}x;

my $word = m/
    ( \w+ )      # it's a word!
/x;

$text =~ m(
    ( \w+        # a word
    )
)x;

$text =~ /
    ( \w+ )      # a word
/xms;

$text =~ s!
    ( \w+ )      # a word
!$1#$2!x;

$text =~ s{
    ( \w+ )      # a word
}{$1 # $2}x;

# no comments
$text =~ /a #b/; $text =~ m/a #b/; $text =~ s/a #b/a #c/; $text =~ s/a#b/
/;
$x = 1;

# no comments in brackets either, unless an /x on the same line allows them
my @ids = $path =~ m{ #([^ /]*)}g;
$text =~ m(a (b #c) #d); $text =~ qr[a #b]i; $text =~ m<a #b>;
$text =~ s{a #b}{c}; $text =~ s{a #b}/c/g; $text =~ s(a #b)
  (c);

$text =~ m{a #b}x; $text =~ s{a #b}{c}gx; $text =~ s{a #b} /c/x;
