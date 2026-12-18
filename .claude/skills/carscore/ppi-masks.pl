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
        add( \$text, \$mask, $token->content, $kind || "?", \@heredocs );
        push @heredocs, $token if $token->isa("PPI::Token::HereDoc");
    }
    return ( $text, $mask );
}

sub add {
    my ( $text, $mask, $content, $kind, $heredocs ) = @_;
    if ( @$heredocs and $content =~ /\A([^\n]*\n)(.*)\z/s ) {
        my ( $first, $rest ) = ( $1, $2 );
        my @pending = splice @$heredocs;
        add( $text, $mask, $first, $kind, [] );
        add( $text, $mask, join( "", $_->heredoc ), "h", [] ), add( $text, $mask, $_->{_terminator_line} // $_->terminator . "\n", "H", [] ) for @pending;
        return add( $text, $mask, $rest, $kind, [] );
    }
    $$text .= $content;
    $$mask .= $content =~ s/[^\n]/$kind/gr;
}
