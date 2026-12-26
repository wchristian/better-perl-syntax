# Package names and "use" lines, also in the middle of a line or with a comment in between.
package Foo;
package # hide this from PAUSE
    Foo::Bar;
package Foo::Bar 1.2 { $x = 1 }
{ package Foo::Baz; sub new { return 1 } }
{ package flock; use warnings::register }
BEGIN { use Foo sub { 1; 2 } } $x = 1;
use Foo { a => 1 }, 'b';
Internals'SvREFCNT $$glob; print Foo'Bar'baz(), 'string';
$main'name = $Some::Package'name . $'name; $object->SUPER'method('string');

# neither of them
my %options = ( package => 1, used => 2 );
$options{package} = $object->package; reuse 5; $use 5;
$x = 1;

# the old package separator behind lowercase names, and strings behind keywords
opendir(getcwd'PARENT, $dir); print lower'case'name('string'); don't('string');
print'string' if $x eq'a' or $x ne'b'; $x = join',', lc'ABC', CORE::lc'ABC'; $x = -e'file';
