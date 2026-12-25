# Several heredocs on one line that share a label, with labels in all spellings, and the text that a rule for them could take
# for their end: one-word lines, words in other cases, and lines that contain the label.
use strict;
use warnings;

my ( $name, $size, $text ) = ( "name", 1, "" );

# lowercase labels and labels with spaces
show( <<"the end", <<"the end" );
it's the first text with $name
the
end
the end.
The end
the end
it's the second text with $name
the end
show( <<'the end', <<'the end', <<'the end' );
it's the first text
the end
it's the "second text
the end
it's the third text
the end
show( <<end, <<end );
it's the first text
send
end of the text
end
it's the "second text
end
show( <<end . "text", lc(<<end) );
it's the first text
end
it's the "second text
end
show( <<"-- ", <<"-- " );
it's the first text
--
-- 
it's the "second text
-- 

# uppercase labels, with other uppercase words alone on their line
show( <<END, <<END );
it's the first text
NOTE
it's the first text
END
it's the "second text
NOTE
it's the second text
END
show( <<'END', <<'END', <<'END' );
WARNING
it's the first text
END
it's the "second text
TODO
END
NOTE
it's the third text
END

# different spellings of the same label
show( <<end, <<"end", <<'end' );
it's the first text
end
it's the "second text
end
it's the third text
end
show( <<~end, <<~end );
    it's the first text
    end
    it's the "second text
    end
show( <<~end, <<end );
    it's the first text
    end
it's the "second text
end
show( <<~'the end', <<~"the end" );
    it's the first text
    the end
    it's the "second text
    the end

# labels that only partly repeat
show( <<one, <<two, <<two );
it's the first text
one
it's the "second text
one
two
it's the third text
two
show( <<two, <<one, <<two );
it's the first text
two
it's the "second text
one
it's the third text
two
show( <<one, <<one, <<two );
it's the first text
one
it's the "second text
one
it's the third text
two

# labels that start or end like the other one
show( <<end, <<ending );
it's the first text
end
it's the "second text
end
ending
show( <<ending, <<end );
it's the first text
ending
it's the "second text
ending
end
show( <<end, <<the_end );
it's the first text
end
it's the "second text
end
the_end
show( <<"the end", <<end );
it's the first text
the end
it's the "second text
the end
end

# one heredoc, with something else on the line that looks like another one
show( "<<end", <<end );
it's the only text
end
show( $size <<$size, <<end );
it's the only text
end
show( '<<end', $size << 2, <<"end" );    # <<end
it's the only text
end
show( <<"" . "text", <<"end" );
it's the first text

it's the "second text

end

# a shift, and no heredoc at all
$size = $size << 1 << 2;
$size = ( $size <<$size ) <<$size;
print "still code", 'and a string';

sub show { $text .= join "", @_ }

# texts with the label of another heredoc on a line of their own
show( <<one, <<two, <<two );
the first text
two
one
the second text
two
the third text
two
show( <<"the end", <<end );
the first text
end
the end
the second text
end
