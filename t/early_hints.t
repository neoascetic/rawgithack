# Upstream (e.g. Cloudflare in front of Codefloe) may answer navigation
# requests with `103 Early Hints` followed by the final response.
# nginx < 1.29.8 treated the 103 as the final response: our headers were
# applied to it, and the real response leaked into the body as is.
#
# nginx cannot emit 103 by itself, so the upstream is an embedded raw TCP mock.

use Test::Nginx::Socket 'no_plan';

use lib 't/lib';
use RawGitHack;

my $UPSTREAM_PORT = 19232;

RawGitHack::setup(upstream_port => $UPSTREAM_PORT);

run_tests();

__DATA__

=== final response after upstream 103 Early Hints gets our headers
--- more_headers
Host: cf.githack.com
Sec-Fetch-Dest: document
--- tcp_listen: 19232
--- tcp_reply eval
"HTTP/1.1 103 Early Hints\r\n" .
"Link: </font.woff2>; rel=preload; as=font\r\n" .
"\r\n" .
"HTTP/1.1 200 OK\r\n" .
"Content-Type: text/plain\r\n" .
"Content-Disposition: attachment; filename=\"early-hints.js\"\r\n" .
"X-Frame-Options: SAMEORIGIN\r\n" .
"X-Content-Type-Options: nosniff\r\n" .
"Strict-Transport-Security: max-age=31536000\r\n" .
"Content-Length: 4\r\n" .
"Connection: close\r\n" .
"\r\n" .
"mock"
--- request
GET /user/repo/branch/early-hints.js
--- error_code: 200
--- response_headers
Content-Type: application/javascript; charset=utf-8
Access-Control-Allow-Origin: *
X-Robots-Tag: none
!Link
!Content-Disposition
!X-Frame-Options
!X-Content-Type-Options
!Strict-Transport-Security
--- response_body chomp
mock
