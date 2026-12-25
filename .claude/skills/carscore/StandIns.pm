# Lets perl read a file to its end although modules it needs are missing or refuse to load, by giving the file empty
# stand-ins for them. token-logs.ps1 loads it with -M for files that perl doesn't compile without it.
#
# A stand-in has the subs that the file imports by name, because perl reads what follows a word differently when it is
# a sub. Names in capitals become constants, which take no arguments, so that a "/" behind them divides. A call of a
# sub that isn't imported by name, such as croak "...", makes perl ask whether it should be predeclared; token-logs.ps1
# then runs perl again with that name in STAND_IN_SUBS.
package StandIns;

# Uses strict and warnings instead of strictures, because the modules that strictures loads would then already be loaded
# for the file.
use strict;
use warnings;
use feature "signatures";
no warnings "experimental::signatures";

my $PROGRAM = $0;

run();

sub run () {
    open my $handle, "<", $PROGRAM or die "$PROGRAM: $!";
    my $source   = do { local $/; <$handle> };
    my @packages = $source =~ /^\s*package\s+(?:#.*\n\s*)?([\w:]+)/mg;

    # Finds the modules next to the file, for copies of a library outside of @INC.
    my $own_path = ( $packages[0] // "" ) =~ s{::}{/}gr;
    push @INC, $1 if $own_path and $PROGRAM =~ m{^(.+)/\Q$own_path\E\.pm$};

    for my $package ( "main", @packages ) {
        define( $package, $_ ) for split / /, $ENV{STAND_IN_SUBS} // "";
    }

    # Turn "use strict" off for everything that is loaded from here on, because it only
    # refuses names whose modules are missing, and doesn't change how perl reads the text.
    no warnings qw( redefine once );
    *strict::import = *strict::unimport = sub { };

    *CORE::GLOBAL::require = \&require_or_stand_in;

    # Keep the file's BEGIN blocks from ending it, as in tests that skip themselves.
    *CORE::GLOBAL::exit =
      sub : prototype(;$) { return is_program(caller) ? () : CORE::exit( $_[0] // 0 ) };
    *CORE::GLOBAL::die = sub { return is_program(caller) ? () : CORE::die(@_) };
    return;
}

sub is_program ( $package, $file, @ ) { $file eq $PROGRAM }

# Gives stand-ins only to the file itself and to the pragmas that load its base classes. Other modules often try whether
# a module exists, and have to get the true answer.
sub require_or_stand_in ( $name = $_ ) {
    my $file = ( caller 0 )[1];
    return CORE::require($name) if $file ne $PROGRAM and $file !~ m{/(?:base|parent)\.pm$};
    return 1                    if $name !~ /^[A-Za-z_]\w*[\/.]/;    # a version of perl
    my $result = eval { CORE::require($name) };
    return $result if $result;
    make_stand_in($name);
    return 1;
}

sub make_stand_in ($path) {
    delete $INC{$path};    # a failed require leaves a read-only entry
    $INC{$path} = "stand-in for $path";
    my $package = $path =~ s/\.pm$//r =~ s{/}{::}gr;
    no strict "refs";
    no warnings;
    *{"${package}::VERSION"}  = sub { 1 };
    *{"${package}::AUTOLOAD"} = sub { return };
    *{"${package}::DESTROY"}  = sub { };
    *{"${package}::import"}   = sub ( $class, @names ) {
        my $importer = caller;
        define( $importer, $_ ) for grep +( defined and not ref ), @names;
        return;
    };
    return;
}

sub define ( $package, $name ) {
    no strict "refs";
    no warnings;
    return if not $name =~ /^&?((?:\w+::)*)([A-Za-z_]\w*)$/;
    my $sub = ( $1 || "${package}::" ) . $2;
    return if defined &{$sub};
    *{$sub} = $2 =~ /^[A-Z][A-Z0-9_]*$/ ? sub () { 1 } : sub { };
    return;
}

1;
