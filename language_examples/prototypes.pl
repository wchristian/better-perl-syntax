# Prototypes are made of sigils, which look like variables and operators elsewhere, such as $) and $;.
sub pair($$) { return "a" }
sub add ($$;$) { return "a" }
sub each_of(&@);
sub merge (\%\[$@%];$) { return "a" }
sub read_line(*;_+) { return "a" }
my $code = sub (&;@) { return "a" };
sub none() { return "a" }

# signatures, also with parameters without a name
sub area ($width, $height = $width * 2, @) { return "a" }
sub third ($, $, $name, $=) { return "a" }
$x = "a";
