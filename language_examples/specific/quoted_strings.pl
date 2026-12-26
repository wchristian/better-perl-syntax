# escaped delimiters in q strings
my $cruft = q{])\},.'";};
my @all = ( q(a\)b), q[a\]b], q<a\>b>, q/a\/b/, q!a\!b!, q{a {b} c}, q{a\\} );
my $after = 1;

# subs with the name of an operator, called with their package
my $called = main::q('string') . main::qw( 'string' );
$after = 1;

# brackets on the line after the operator
my $raw = q
    {a $b};

my $text = qq
    {a $b};

my @words = qw
    ( a b );

# letters and digits as delimiters, which need a space in front of them
$text =~ m xa"bcx; $text !~ m 0^\0?$|a"b$0; $x = qr mit's textm;
$text =~ s xa'bxc"dxg; $text =~ s eaeuc "b"eg; $text =~ tr xabxcdx;
$x = q Xit's textX . qq zit's $text herez; print q 1it's text1 if $x eq q yit'sy;

# methods, subs, file tests and keys instead
$point->y if $visible && $point->is_visible; $point->s and print "and" and die;
main::y if $visible && is_visible(); $size = -s shift @list if @list && shift @list;
$size = $point{y} if $visible && is_visible(); $size = $point->q or die "for or against";
