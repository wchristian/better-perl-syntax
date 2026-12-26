$file->print("text");
$file->print;
my @keys = $hash->keys;
$iterator->next if $iterator->more;
$query->and(1)->or(2)->not(3)->return(4);

$point->x(1) + $point->y(2) + $point->y;
$object->s(1);
$object->q(5);

Module->import(1);
$self->SUPER::print(length($text));

$object
    ->print(1)
    ->sort;

# an arrow at the end of a line, with a method on a later one that can have the name of any keyword or operator
$object->
    m # it's a method
    ( 'text', "it's" );

$object-> # it's a comment

    # it's a comment
    q( 'text', "it's" )->
    print(1)->
    SUPER::s("it's")->
    sort;

$object->
    y if $visible && $object->is_visible;

$object->
    $method( 'text', "it's" );

$object->
    { m }[0];

# not behind a comment with an arrow at its end ->
m # it's a comment
    {it's "a regex};

$object->$method(1);
print $hash->{print}, $array->[0], $code->(1), $array->@*;

# a sub in a package can also have the name of a keyword, builtin or operator, but CORE:: means the builtin
my $order = Type::Tiny::cmp( $left, $right ) + Foo::bar(1) + Foo::print (2) + Foo::state(3) + ::shift(4);
Foo::if( Foo::return(1), Foo::and(2), Foo::sub(3), Foo::y(4) ); my @sorted = sort Foo::cmp @list;
Foo::print::name(1); Foo::map->new; my $line = CORE::shift(@list) . CORE::GLOBAL::die($line);
print Foo::STDERR "text";
