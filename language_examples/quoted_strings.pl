# escaped delimiters in q strings
my $cruft = q{])\},.'";};
my @all = ( q(a\)b), q[a\]b], q<a\>b>, q/a\/b/, q!a\!b!, q{a {b} c}, q{a\\} );
my $after = 1;
