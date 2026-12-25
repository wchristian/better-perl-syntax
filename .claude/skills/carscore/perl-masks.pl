# Writes a mask for each Perl file from what perl's own lexer read in it: the same lines, with each character replaced by
# a letter for its kind. The token logs come from token-logs.ps1; the comment that token-log.patch adds describes them.
# Usage: perl-masks.pl <folder of token logs> <output folder> < list of files, one per line
# Prints a line per file: "ok" or the reason why it gets no mask, a tab and the file. It makes no mask it can't
# confirm: perl has to have read the whole file without an error that can make it misread the text, and each range in
# the log has to start and end with characters that fit its kind.
#
# The letters:
#   c comment    p POD    d what follows __END__ or __DATA__    n number    v variable    g glob
#   s string, prototype    r regex    S substitution    t transliteration    C comment inside a regex
#   h heredoc and its <<LABEL    H line that ends a heredoc    f picture line of a format
#   l <...>    L what is read inside <...>, or a variable there
#   q string without quotes: a word before "=>" or alone in a subscript, or an attribute's arguments
#   w all other code, also in the replacement of an s///e
# Variables and code inside strings and regexes count as part of these.
use strictures 2;
use experimental qw( signatures postderef );
use Digest::MD5 'md5_hex';
use Feature::Compat::Try;
use Path::Tiny 'path';

my %QUOTE_LETTER = (
    q  => "s",
    qq => "s",
    qw => "s",
    qx => "s",
    m  => "r",
    qr => "r",
    s  => "S",
    tr => "t",
    y  => "t",
);

# The errors after which perl may have read the text wrongly. It reads it correctly to the end in spite of others, such
# as a name that "use strict" refuses.
my $MISREAD =
  qr/syntax error|found where operator expected|Can't find string terminator|too many errors/;

run(@ARGV);

sub run ( $logs, $out ) {
    chomp( my @files = <STDIN> );
    for my $file (@files) {
        my $target = path( $out, md5_hex($file) );
        try {
            $target->spew_raw( "$file\n", mask_of( $file, path( $logs, md5_hex($file) ) ) );
            print "ok\t$file\n";
        }
        catch ($problem) {
            chomp $problem;
            $target->remove;
            print "$problem\t$file\n";
        }
    }
    return;
}

sub mask_of ( $file, $log ) {
    die "file is gone\n" if not -e $file;
    my $source = path($file)->slurp_raw =~ s/\r\n/\n/gr;
    die "not ASCII\n" if $source =~ /[^\x00-\x7f]/;
    die "over 400 KB\n" if length $source > 400_000;

    my $status     = path("$log.status")->slurp_raw;
    my @events     = path("$log.log")->exists ? split /\n/, path("$log.log")->slurp_raw : ();
    my $read_all   = grep $_ eq "Z", @events;
    my ($obstacle) = map /^X (.*)/, @events;
    die "perl doesn't compile it\n"
      if $status !~ /syntax OK/ and ( not $read_all or $status =~ $MISREAD );
    die "$obstacle\n"                  if $obstacle;
    die "perl stopped reading early\n" if not $read_all;

    my $line_starts = [0];
    push $line_starts->@*, pos $source while $source =~ /\n/g;
    my $text = {
        source      => $source,
        mask        => $source =~ s/\S/w/gr,
        line_starts => $line_starts,
        quotes      => [undef],                # the log counts them from 1
        buffers     => [],
        operator    => "",
    };
    paint_event( $text, split / /, $_, 2 ) for @events;
    paint( $text, $text->{pod_start}, length $source, "p" ) if defined $text->{pod_start};
    paint_words_before_arrows($text);
    return $text->{mask};
}

sub paint_event ( $text, $kind, $details = "" ) {
    return                                             if $kind eq "Z";
    return add_buffer( $text, $kind eq "b", $details ) if $kind =~ /[Bb]/;
    my ( $buffer, @numbers ) = split / /, $details;
    return paint_heredoc_body( $text, $buffer, @numbers ) if $kind eq "h";
    return paint_pod( $text, $buffer )                    if $kind eq "p";

    push $text->{quotes}->@*, undef if $kind eq "Q";
    my ( $start, $end ) = $buffer    #
      ? buffer_range( $text->{buffers}[$buffer], @numbers[ 1, 3 ] )
      : file_range( $text, @numbers );
    return if not defined $start;
    return paint_token( $text, $kind, $start, $end )
      if not $buffer
      or $text->{buffers}[$buffer]{is_code};
    paint( $text, $start, $end, "C" )
      if $kind eq "c" and $text->{buffers}[$buffer]{letter} =~ /[rS]/;
    return;
}

# Keeps the places of a quote's contents in the file, because the events in a buffer count from its start.
sub add_buffer ( $text, $is_code, $details ) {
    my ( $buffer, $quote_number, $copy ) = $details =~ /^(\d+) (\d+) (.*)/;
    return if not my $quote = $text->{quotes}[$quote_number];
    $copy =~ s/\\(.)/$1 eq "n" ? "\n" : $1/ge;
    $text->{buffers}[$buffer] = {
        positions => positions( $text, $quote, $copy, $is_code ),
        is_code   => $is_code,
        letter    => $quote->{letter},
    };
    return if not $is_code;
    my ( $start, $length ) = ( $quote->{start} + 1, $quote->{end} - $quote->{start} - 2 );
    substr( $text->{mask}, $start, $length ) =
      substr( $text->{source}, $start, $length ) =~ s/\S/w/gr;
    return;
}

# Finds the place of each character of a quote's copy in the file. The copy lacks the backslashes in front of
# delimiters, and the code of an s///e has "do {" and "}" around it, with an "eval" in front for each further "e".
sub positions ( $text, $quote, $copy, $is_code ) {
    my $raw = substr $text->{source}, $quote->{start} + 1, $quote->{end} - $quote->{start} - 2;
    my $prefix    = $is_code && $copy =~ s/^((?:eval )*do \{)(.*)\}$/$2/s ? $1 : "";
    my @positions = (undef) x length $prefix;
    my $at        = 0;
    for my $character ( split //, $copy ) {
        $at++ if substr( $raw, $at, 1 ) ne $character and substr( $raw, $at, 1 ) eq "\\";
        die "copy of a quote doesn't fit the file\n" if substr( $raw, $at, 1 ) ne $character;
        push @positions, $quote->{start} + 1 + $at++;
    }
    return \@positions;
}

sub paint_heredoc_body ( $text, $first_line, $last_line ) {
    my ( $start, $end, $after ) = map line_start( $text, $_ ), $first_line, $last_line,
      $last_line + 1;
    paint( $text, $start, $end,   "h" );
    paint( $text, $end,   $after, "H" );
    return;
}

sub paint_pod ( $text, $last_line ) {
    paint( $text, $text->{pod_start}, line_start( $text, $last_line + 1 ), "p" );
    $text->{pod_start} = undef;
    return;
}

sub line_start ( $text, $line ) { $text->{line_starts}[ $line - 1 ] // length $text->{source} }

# Paints spaces inside of a token as well, because compare-with-masks.js counts a mistake once per stretch of a letter,
# and a comment coloured as a string would otherwise be as many mistakes as it has words.
sub paint ( $text, $start, $end, $letter ) {
    die "log leaves the file\n" if $start > $end or $end > length $text->{source};
    substr( $text->{mask}, $start, $end - $start ) =~ s/[^\n]/$letter/g;
    return;
}

sub buffer_range ( $buffer, $start, $end ) {
    return if not $buffer or $end <= $start and not $start;
    my ( $first, $last ) = $buffer->{positions}->@[ $start, $end > $start ? $end - 1 : $start - 1 ];
    return if not defined $last;
    return $last + 1, $last + 1 if $end == $start;
    return if not defined $first;
    return $first, $last + 1;
}

sub file_range ( $text, $start_line, $start_column, $end_line, $end_column ) {
    return if not $start_line;    # code that perl puts in front of the file
    return line_start( $text, $start_line ) + $start_column,
      line_start( $text, $end_line ) + $end_column;
}

sub paint_token ( $text, $kind, $start, $end ) {
    my $content = substr $text->{source}, $start, $end - $start;
    if    ( $kind eq "P" )    { $text->{pod_start} = $start }
    elsif ( $kind eq "A" )    { $text->{attribute} = $start }
    elsif ( $kind =~ /^M/ )   { $text->{modifiers} = $start }
    elsif ( $kind eq "m" )    { paint_modifiers( $text, $end ) }
    elsif ( $kind eq "Q" )    { paint_quote( $text, $start, $content ) }
    elsif ( $kind eq "v" )    { paint_variable( $text, $start, $content ) }
    elsif ( $kind =~ /[IG]/ ) { paint_angle_brackets( $text, $start, $content, $kind ) }
    elsif ( $kind eq "E" )    { paint( $text, $end,   length $text->{source}, "d" ) }
    elsif ( $kind eq "F" )    { paint( $text, $start, $end,                   "f" ) }
    elsif ( $kind eq "c" ) { paint_expected( $text, $start, $content, "c", qr/^#/ ) }
    elsif ( $kind eq "H" ) { paint_expected( $text, $start, $content, "h", qr/^<</ ) }
    elsif ( $kind eq "n" ) { paint_expected( $text, $start, $content, "n", qr/^[\d.v][\w.+-]*$/ ) }
    elsif ( $kind eq "k" ) { paint_expected( $text, $start, $content, "q", qr/^\s*[\w:']+$/ ) }
    elsif ( $kind eq "O" ) {
        paint_expected( $text, $start, $content, $QUOTE_LETTER{$content},
            qr/^(?:q[qwxr]?|[msy]|tr)$/ );
        $text->{operator} = $content;
    }
    else { die "unknown event $kind\n" }
    return;
}

sub paint_expected ( $text, $start, $content, $letter, $regex ) {
    expect( $content, $regex );
    paint( $text, $start, $start + length $content, $letter );
    return;
}

sub expect ( $content, $regex ) {
    die "log doesn't fit the file: " . substr( $content, 0, 30 ) . "\n" if $content !~ $regex;
    return;
}

sub paint_modifiers ( $text, $end ) {
    my $start = $text->{modifiers};
    expect( substr( $text->{source}, $start, $end - $start ), qr/^[a-z]*$/ );
    paint( $text, $start, $end, substr $text->{mask}, $start - 1, 1 );
    $text->{operator} = "";
    return;
}

sub paint_quote ( $text, $start, $content ) {
    my $closing = substr( $content, 0, 1 ) =~ tr/([{</)]}>/r;
    die "quote doesn't end with its delimiter: " . substr( $content, 0, 30 ) . "\n"
      if length $content < 2
      or substr( $content, -1 ) ne $closing;
    my $end    = $start + length $content;
    my $letter = quote_letter( $text, $start );
    paint( $text, $start, $end, $letter );
    $text->{quotes}[-1] = { start => $start, end => $end, letter => $letter };
    $text->{operator}   = "" if $letter !~ /[rSt]/;
    $text->{attribute}  = undef;
    return;
}

sub quote_letter ( $text, $start ) {
    return $QUOTE_LETTER{ $text->{operator} } if $text->{operator};
    my $delimiter = substr $text->{source}, $start, 1;
    return "s"                        if $delimiter =~ /["'`]/;
    return "r"                        if $delimiter eq "/";
    return "l"                        if $delimiter eq "<";
    die "quote without an operator\n" if $delimiter ne "(";
    return "s"                        if not defined $text->{attribute};
    return substr( $text->{source}, 0, $start ) =~ /\bprototype$/ ? "s" : "q";
}

# Leaves the brackets of ${name} out, and starts $#name at its "$", because perl's lexer names it from the "#" on.
sub paint_variable ( $text, $start, $content ) {
    expect( $content, qr/^[\$\@%&*#]/ );
    if ( $content =~ /^#/ ) {
        $start--;
        $content = "\$$content";
    }
    my $letter    = $content =~ /^\*/ ? "g" : "v";
    my ($bracket) = $content =~ /^ ( (?: \$\# | . ) \s* \{ \s* )/x;
    my $name      = $bracket ? substr( $content, length $bracket ) =~ s/\s*\}$//r : $content;
    $start += length( $bracket // "" );
    paint( $text, $start, $start + length $name, $letter );
    return;
}

sub paint_angle_brackets ( $text, $start, $content, $kind ) {
    paint_expected( $text, $start, $content, "l", qr/^<.*>$/s );
    my $read = $kind eq "I" ? qr/[^<>]+/ : qr/\$ (?: \w+ | \{\w+\} )/x;
    paint( $text, $start + $-[0], $start + $+[0], "L" ) while $content =~ /$read/g;
    return;
}

# Includes words such as v1, which perl's lexer first reads as a number.
sub paint_words_before_arrows ($text) {
    while ( $text->{source} =~ / (?<! [\w:'] ) ( [\w:']+ ) \s* => /xg ) {
        my ( $start, $end, $word ) = ( $-[1], $+[1], $1 );
        my $letters = substr $text->{mask}, $start, $end - $start;
        paint( $text, $start, $end, "q" )
          if $letters =~ /^w+$/
          or $letters =~ /^n+$/ and $word =~ /^v/;
    }
    return;
}
