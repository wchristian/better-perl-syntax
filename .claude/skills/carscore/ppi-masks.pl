# Writes a mask for each Perl file: the same lines, with each character replaced by a letter for the kind of token PPI sees there.
# Usage: ppi-masks.pl <output folder> < list of files, one per line
use strict;
use warnings;
use PPI::Tokenizer;
use Digest::MD5 'md5_hex';

my ($out) = @ARGV;
my @kinds = (
    [ "PPI::Token::Pod"                    => "p" ],
    [ "PPI::Token::Comment"                => "c" ],
    [ "PPI::Token::Whitespace"             => " " ],
    [ "PPI::Token::Number"                 => "n" ],
    [ "PPI::Token::Symbol"                 => "v" ],
    [ "PPI::Token::ArrayIndex"             => "v" ],
    [ "PPI::Token::Cast"                   => "k" ],
    [ "PPI::Token::Operator"               => "o" ],
    [ "PPI::Token::Quote"                  => "s" ],
    [ "PPI::Token::QuoteLike::Regexp"      => "r" ],
    [ "PPI::Token::QuoteLike::Readline"    => "l" ],
    [ "PPI::Token::QuoteLike"              => "s" ],
    [ "PPI::Token::HereDoc"                => "h" ],
    [ "PPI::Token::Regexp::Substitute"     => "S" ],
    [ "PPI::Token::Regexp::Transliterate"  => "t" ],
    [ "PPI::Token::Regexp"                 => "r" ],
    [ "PPI::Token::Structure"              => "x" ],
    [ "PPI::Token::Word"                   => "w" ],
    [ "PPI::Token::Label"                  => "w" ],
    [ "PPI::Token::Prototype"              => "a" ],
    [ "PPI::Token::Attribute"              => "w" ],
    [ "PPI::Token::Separator"              => "d" ],
    [ "PPI::Token::End"                    => "d" ],
    [ "PPI::Token::Data"                   => "d" ],
);

chomp( my @files = <STDIN> );
for my $file (@files) {
    my $target = "$out/" . md5_hex($file);
    next if -e $target;
    open my $in, "<:raw", $file or next;
    my $source = do { local $/; <$in> };
    $source =~ s/\r\n/\n/g;
    next if $source =~ /[^\x00-\x7f]/ or length $source > 400_000;
    my ( $text, $mask ) = eval { local $SIG{ALRM} = sub { die "timeout" }; alarm 60; my @r = mask_of($source); alarm 0; @r };
    next if !defined $text or $text ne $source;
    open my $handle, ">:raw", "$target.tmp" or die $!;
    print $handle "$file\n$mask";
    close $handle;
    rename "$target.tmp", $target;
}

sub mask_of {
    my ($source) = @_;
    my $tokens = PPI::Tokenizer->new( \$source )->all_tokens or return;
    my ( $text, $mask, @heredocs ) = ( "", "" );
    for my $token (@$tokens) {
        my ($kind) = map $_->[1], grep $token->isa( $_->[0] ), @kinds;
        $kind = "g" if $kind and $kind eq "v" and $token->content =~ /^\*/;
        add( \$text, \$mask, $token->content, kinds_of( $token, $kind || "?" ), \@heredocs );
        push @heredocs, $token if $token->isa("PPI::Token::HereDoc");
    }
    return ( $text, $mask );
}

# Returns one kind letter for each character of the token. Two kinds of tokens that PPI keeps as text are Perl code,
# so they get the kinds of their own tokens, as PPI sees them when it parses them alone: the replacement part of an
# s///e, and a prototype with variable names, which is a signature in a file where PPI didn't see the feature turned on.
# The prototype in a ":prototype(...)" attribute counts as a string, like a prototype token, which is a quote in PPI,
# because PPI makes the whole attribute one word.
sub kinds_of {
    my ( $token, $kind ) = @_;
    my $kinds = $token->content =~ s/[^\n]/$kind/gr;
    if ( $token->isa("PPI::Token::Attribute") and my ($prototype) = $token->content =~ /\Aprototype(\(.*)\z/s ) {
        return "wwwwwwwww" . $prototype =~ s/[^\n]/s/gr;
    }
    if ( $token->isa("PPI::Token::Prototype") and $token->content =~ /[\$\@%][A-Za-z_]/ ) {
        my ( $text, $code_kinds ) = mask_of( $token->content );
        return defined $text && $text eq $token->content ? $code_kinds : $kinds;
    }
    return $kinds if not $token->isa("PPI::Token::Regexp::Substitute") or not $token->get_modifiers->{e};
    my $replacement = $token->{sections}[1] or return $kinds;
    my $code = substr $token->content, $replacement->{position}, $replacement->{size};
    my ( $text, $code_kinds ) = mask_of($code);
    substr( $kinds, $replacement->{position}, $replacement->{size} ) = $code_kinds if defined $text and $text eq $code;
    return $kinds;
}

sub add {
    my ( $text, $mask, $content, $kinds, $heredocs ) = @_;
    if ( @$heredocs and $content =~ /\A([^\n]*\n)/ ) {
        my $first   = length $1;
        my @pending = splice @$heredocs;
        add( $text, $mask, substr( $content, 0, $first ), substr( $kinds, 0, $first ), [] );
        for (@pending) {
            my ( $body, $end ) = ( join( "", $_->heredoc ), $_->{_terminator_line} // $_->terminator . "\n" );
            add( $text, $mask, $body, $body =~ s/[^\n]/h/gr, [] ), add( $text, $mask, $end, $end =~ s/[^\n]/H/gr, [] );
        }
        return add( $text, $mask, substr( $content, $first ), substr( $kinds, $first ), [] );
    }
    $$text .= $content;
    $$mask .= $kinds;
}
