package RawGitHack;

# Common setup for rawgithack tests.
#
# The project config is inlined into http_config with proxy_pass pointed to
# the Test::Nginx server itself, so every test describes the upstream
# responses in its own `--- config` section.
#
# Usage:
#   use Test::Nginx::Socket 'no_plan';
#   use lib 't/lib';
#   use RawGitHack;
#   RawGitHack::setup();
#   run_tests();
#
# Pass `upstream_port => N` to setup() to point all upstreams at another port
# (e.g. at an embedded `--- tcp_listen` mock) instead of the test server.

use strict;
use warnings;

use Test::Nginx::Util ();

my $CONF_PATH = 'rawgithack.conf';
my $DEFAULT_HOST = 'raw.githack.com';

sub load_conf {
  my $port = shift;

  my $conf = do {
    local (@ARGV, $/) = ($CONF_PATH);
    <>;
  };

 my ($map) = $conf =~ /map \$host \$rg_origin \{(.*?)\}/s
    or die "rg_origin map not found in $CONF_PATH";
  my $upstreams = join '', map { "upstream $_ { server 127.0.0.1:$port; }\n" } $map =~ /\s(\S+);/g;

  $conf =~ s{proxy_pass https://\$rg_origin;}{proxy_pass http://\$rg_origin;}
    or die "proxy_pass not found in $CONF_PATH";
  return $upstreams . $conf;
}

sub setup {
  my %opt = @_;

  Test::Nginx::Util::use_hup();

  my $conf = load_conf($opt{upstream_port} // $Test::Nginx::Util::ServerPort);

  Test::Nginx::Util::add_block_preprocessor(sub {
    my $block = shift;
    $block->set_value("http_config", $conf . ($block->http_config // ''));
    $block->set_value("server_name", "127.0.0.1");
    $block->set_value("config", $block->config // '');
    my $more = $block->more_headers // '';
    $block->set_value(
      "more_headers",
      ($more =~ /^Host:/mi ? '' : "Host: $DEFAULT_HOST\n") . $more);
  });
}

1;
