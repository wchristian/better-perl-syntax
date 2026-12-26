# Typeglobs, and multiplications next to them.
*foo = sub { 1 };
*Foo::bar = \&foo;
*{"Foo::$name"} = \$value;
*$name = $code;
local *STDOUT;
local ( *_, *s ) = ( \@list, \*STDERR );
my $code = *foo{CODE} || *{$glob}{IO};
open *FH, "<", $file or die;
$class->new( \*STDIN, *::main, *STDERR{IO} );
print {*STDERR} $glob->**, $glob->*{IO};
*LIST_SEPARATOR = *" ;
*POSTMATCH = *'; *PROGRAM_NAME = *0;
*ERRNO = *!, *WARNING = *^W, *OS_ERROR = *!{HASH};
*FORMAT_LINE_BREAK_CHARACTERS = *: ; my $glob = $x ? *foo : *bar;
*isn't = \&isnt;
my $name = *${^LAST_FH}{NAME}, tied *${$fh};

my $area = $width *$height * 2 *$depth;
$area = ( 1 + 2 )*$width + $size[0]*$size{x}*length($name);
$area = $width
  * $height ** 2;
$area *= 2;
$area = $width *$size{x} * $size{y};

# behind a function with its package, and behind the class of "new"
my $pager = new IO::Pager *STDOUT, "IO::Pager::Unbuffered";
Foo::bar *STDOUT, 1;
$area = Foo::WIDTH *$height + Time::HiRes::time *$width + $new *$height + $object->new *$width;
