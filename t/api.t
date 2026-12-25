use strict;
use warnings;
use FindBin;
use Cwd qw(abs_path);
use Test::More;
use Test::Mojo;
use Mojo::Server;
use Mojo::JSON qw(true);

chdir "$FindBin::Bin/.." or die "Cannot enter project directory: $!";
my $t = Test::Mojo->new(Mojo::Server->new->load_app(abs_path('app.pl')));

# Every previously supported shape keeps its result contract.
my $pi = 3.141592653589793;
my @valid = (
    ['area/square',      {side => 3},                          9],
    ['area/rectangle',   {length => 10, breadth => 5},         50],
    ['area/circle',      {radius => 2},                        4 * $pi],
    ['area/triangle',    {base => 4, height => 3},             6],
    ['volume/cube',     {side => 4},                           64],
    ['volume/cuboid',   {length => 2, breadth => 3, height => 4}, 24],
    ['volume/sphere',   {radius => 3},                         36 * $pi],
    ['volume/cylinder', {radius => 2, height => 3},             12 * $pi],
    ['volume/cone',     {radius => 2, height => 3},             4 * $pi],
    ['area/rectangle',  {length => '2.5', breadth => 4},       10],
    ['volume/cube',     {side => 0},                            0],
);
for my $case (@valid) {
    my ($path, $body, $expected) = @$case;
    subtest "valid $path" => sub {
        $t->post_ok("/api/$path" => json => $body)->status_is(200)->json_has('/result');
        my $actual = $t->tx->res->json('/result');
        ok(defined($actual) && abs($actual - $expected) < 1e-9, 'result matches');
    };
}

my @invalid = (
    ['area/circle', [],                    'Expected a JSON object'],
    ['area/circle', 'not an object',       'Expected a JSON object'],
    ['area/circle', {},                    'Invalid dimension: radius'],
    ['area/circle', {radius => undef},     'Invalid dimension: radius'],
    ['area/circle', {radius => []},        'Invalid dimension: radius'],
    ['area/circle', {radius => {}},        'Invalid dimension: radius'],
    ['area/circle', {radius => true},      'Invalid dimension: radius'],
    ['area/circle', {radius => 'hello'},   'Invalid dimension: radius'],
    ['area/circle', {radius => -2},        'Invalid dimension: radius'],
    ['area/circle', {radius => 'NaN'},     'Invalid dimension: radius'],
    ['area/circle', {radius => 'Inf'},     'Invalid dimension: radius'],
    ['area/circle', {radius => '1e999'},   'Invalid dimension: radius'],
    ['area/circle', {radius => 1e308},     'Result is outside the supported numeric range'],
    ['area/rectangle', {length => 2},      'Invalid dimension: breadth'],
    ['volume/cuboid', {length => 2, breadth => 3}, 'Invalid dimension: height'],
    ['volume/cube', {side => -1},          'Invalid dimension: side'],
    ['volume/sphere', {radius => 1e200},   'Result is outside the supported numeric range'],
    ['volume/cone', {radius => 2, height => []}, 'Invalid dimension: height'],
    ['area/unknown', {},                   'Invalid shape'],
    ['volume/unknown', {},                 'Invalid shape'],
);
for my $case (@invalid) {
    my ($path, $body, $expected) = @$case;
    subtest "invalid $path: $expected" => sub {
        $t->post_ok("/api/$path" => json => $body)->status_is(400)->json_is('/error', $expected);
    };
}

$t->post_ok('/api/area/circle' => {'Content-Type' => 'application/json'} => '{bad-json')
    ->status_is(400)->json_is('/error', 'Expected a JSON object');
$t->get_ok('/')->status_is(302)->header_is('Location', '/index.html');
$t->get_ok('/index.html')->status_is(200);
done_testing;
