# Turns masks made from PPI (ppi-masks.pl in d:/cpan/perl-syntax-caravan-work/tools) into ones with the letters of
# perl-masks.pl, for the files that perl can't read. Corrects what PPI is known to read differently from perl, so that
# no highlighter gets a mistake where only PPI is wrong.
# Usage: ppi-to-perl-masks.pl <folder of PPI's masks> <output folder> < list of files, one per line
# Prints "PPI" and the file for each mask, and "PPI has no mask" and the file where one is missing.
# To check it, run it on files that perl can read, and compare the result with perl's masks, with compare-masks.js in
# the same tools folder.
use strictures 2;
use experimental qw( signatures postderef );
use Digest::MD5 'md5_hex';
use Path::Tiny 'path';

run(@ARGV);

sub run ( $ppi_masks, $out ) {
    chomp( my @files = <STDIN> );
    for my $file (@files) {
        my $ppi_mask = path( $ppi_masks, md5_hex($file) );
        if ( not $ppi_mask->exists ) {
            print "PPI has no mask\t$file\n";
            next;
        }
        my $source = path($file)->slurp_raw =~ s/\r\n/\n/gr;
        my $mask   = $ppi_mask->slurp_raw   =~ s/^.*\n//r;
        path( $out, md5_hex($file) )->spew_raw( "$file\n", corrected( $source, $mask ) );
        print "PPI\t$file\n";
    }
    return;
}

sub corrected ( $source, $mask ) {
    my $repaint = sub ( $letters, $regex, $letter ) {
        while ( $source =~ /$regex/g ) {
            my ( $start, $length ) = ( $-[1], $+[1] - $-[1] );
            next if substr( $mask, $start, $length ) !~ /^[$letters\s]+$/;
            substr( $mask, $start, $length ) =~ s/[^\n]/$letter/g;
        }
        return;
    };

    # Placeholders in Dancer2's templates for new applications, which aren't Perl.
    $repaint->( "wnoxkv?", qr/(\[d2% .*? %2d\])/x, "w" );

    # An array or hash named "$", like @$, which PPI takes for the start of a dereference.
    $repaint->( "kv", qr/([\@%]\$)(?=[\s;,)])/, "v" );

    # A <$fh> behind the block of a map or grep, which PPI takes for comparisons.
    $repaint->( "a-zA-Z", qr/(?<=\}\s)(<\$\w+>)/, "l" );
    $repaint->( "l",      qr/<([^<>\n]+)>/,       "L" );

    # The brackets of ${^NAME}, which aren't part of the variable for perl.
    $repaint->( "v", $_, "w" ) for qr/([\$\@%]\{)\^\w/, qr/[\$\@%]\{\^\w+(\})/;

    mark_operators_in_numbers( $source, \$mask );
    mark_regex_comments( $source, \$mask );
    $mask =~ tr/koxa?/wwwsw/;
    $repaint->( "w", qr/(?<![\w:'])([\w:']+)\s*=>/, "q" );

    # Everything behind __END__ or __DATA__, POD included.
    while ( $source =~ /^(__(?:END|DATA)__)$/mg ) {
        my $end = $+[1];
        next if substr( $mask, $-[1], $end - $-[1] ) !~ /^w+$/;
        substr( $mask, $end ) =~ s/\S/d/g;
        last;
    }
    return $mask;
}

# Marks the "-" of -1, which is an operator for perl, and the "." in $code.2 and foo().2, which joins strings.
sub mark_operators_in_numbers ( $source, $mask ) {
    my @number_starts;
    push @number_starts, $-[0] while $mask->$* =~ /(?<!n)n/g;
    for my $start ( grep $_ > 0, @number_starts ) {
        next if substr( $source, $start - 1, 2 ) !~ /-\z|^[\w)\]}]\./;
        substr( $mask->$*, $start, 1 ) = "w";
    }
    return;
}

# Marks the comments of regexes that end with an "x" among their modifiers.
sub mark_regex_comments ( $source, $mask ) {
    while ( $mask->$* =~ /(r[r\n]*|S[S\n]*)/g ) {
        my ( $start, $regex ) = ( $-[1], substr $source, $-[1], $+[1] - $-[1] );
        next if $regex !~ /[^\w\s][a-z]*x[a-z]*\s*\z/;
        substr( $mask->$*, $start + $-[1], $+[1] - $-[1] ) =~ s/[^\n]/C/g
          while $regex =~ /(?<=\s)(#.*)/g;
        pos( $mask->$* ) = $start + length $regex;
    }
    return;
}
