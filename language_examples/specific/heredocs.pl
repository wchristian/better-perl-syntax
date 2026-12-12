# Heredocs, whose text starts on the line after the marker, while the rest of the marker's line is still code.
print_text( <<"END", 1 );
text with $variable and "quotes"
END
my $after_parentheses = 1;

my %texts = (
    first  => <<'END',
text without $variable
END
    second => <<END . "more", # a comment
text with $variable
END
    third  => 3,
);

print $handle <<END if $texts{first};
  END is only at the start of a line
END

sub usage { return <<'' }
ends at an empty line

my $indented = lc(<<~END);
    text with $variable
    END

my $literal = [ <<\END ];
text without $variable
END

my $output = trim( <<`END` );
ls $directory
END

my $query = $database->prepare( <<"SQL" );
SELECT * FROM users WHERE id = $id
SQL

print_texts( <<"ONE", <<"TWO" );
first text
ONE
second text
TWO

# no heredocs
my $shifted = 1 << SIZE;
my $string = 'a <<"END" in a string'; # and <<"END" in a comment
my $last = $number << 2;

# directly behind a word, or behind a "\ "
show(sprintf<<END, $name);
Dear %s
END

print STDERR<<END;
Dear $name
END

init( \ <<"END" );
Dear $name
END

# directly behind a bracket or an operator
show([<<"END", 1]);
Dear $name
END

show($text||<<END, 1);
Dear $name
END
$name = 1;

# two on one line, and a shift behind one
show(<<"ONE", <<'TWO', 1 << 2);
Dear $name
ONE
Dear $name
TWO
$name = 1;

# a "<<" in a string from q(), qq{} and friends, which starts no heredoc
$code = q($_=<<'';y;a;b;);
$name = 1;

# several with the same label on one line
show(<<END, <<END, <<END);
first $text with a " quote
END
second $text
END
third $text
END

show(<<'END', <<'END');
first $text
END
second $text
END

show(<<ONE, <<TWO, <<TWO);
first text
ONE
second text
TWO
third text
TWO
$name = 1;

# several with the same label on one line, in lowercase or with spaces, and with other words alone on a line of the text
show(<<"the end", <<"the end");
first $text with a " quote
the end
second $text
the end

show(<<'eot', <<eot, <<"eot");
first text
TODO
eot
second text
eot
third $text
eot

show(<<END, <<END);
first text
TODO
END
second text
END

show(<<end, 1); # <<end
only text
end
$name = 1;

# several with different labels on one line, with the label of another one alone on a line of the text
show(<<one, <<'two', <<"the end", <<~four);
first $text with a " quote
two
the end
four
one
second $text, which isn't a variable
one
two
third $text
two
the end
    fourth $text
    one
    four

show(<<"", <<"");
first $text with a " quote

second $text with a " quote

$name = 1;
