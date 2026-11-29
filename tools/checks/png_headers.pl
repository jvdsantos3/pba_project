#!/usr/bin/perl
# usage: png_headers.pl <file>...   prints "BAD <file>" for files without a PNG signature; "OK <n>" at the end
my ($n, $bad) = (0, 0);
for my $f (@ARGV) {
  $n++;
  open(my $h, '<:raw', $f) or do { print "BAD $f (cannot open)\n"; $bad++; next };
  read($h, my $sig, 8); close $h;
  if ($sig ne "\x89PNG\r\n\x1a\n") { print "BAD $f\n"; $bad++ }
}
print "CHECKED $n BAD $bad\n";
exit($bad ? 1 : 0);
