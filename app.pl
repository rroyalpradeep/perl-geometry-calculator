#!/usr/bin/env perl
use Mojolicious::Lite;
use lib "lib";
use MyMath::Area qw(circle rectangle triangle square);
use MyMath::Volume qw(cube cuboid sphere cylinder cone);
use JSON::MaybeXS;
use Scalar::Util qw(looks_like_number);
use POSIX qw(isfinite);

# Serve frontend static files
get '/' => sub {
    my $c = shift;
    $c->redirect_to('/index.html');
};

# Keep accepted dimensions explicit for each shape; validate before arithmetic.
my %areas = (
    circle    => [\&circle, qw(radius)],
    rectangle => [\&rectangle, qw(length breadth)],
    triangle  => [\&triangle, qw(base height)],
    square    => [\&square, qw(side)],
);
my %volumes = (
    cube      => [\&cube, qw(side)],
    cuboid    => [\&cuboid, qw(length breadth height)],
    sphere    => [\&sphere, qw(radius)],
    cylinder  => [\&cylinder, qw(radius height)],
    cone      => [\&cone, qw(radius height)],
);

sub render_calculation {
    my ($c, $shapes) = @_;
    my $shape = $c->param('shape');
    return $c->render(json => { error => "Invalid shape" }, status => 400)
        unless exists $shapes->{$shape};

    my $data = $c->req->json;
    return $c->render(json => { error => "Expected a JSON object" }, status => 400)
        unless ref($data) eq 'HASH';

    my ($calculate, @fields) = @{$shapes->{$shape}};
    my @dimensions;
    for my $field (@fields) {
        my $value = $data->{$field};
        return $c->render(json => { error => "Invalid dimension: $field" }, status => 400)
            unless defined($value) && !ref($value) && looks_like_number($value)
                && isfinite($value) && $value >= 0;
        push @dimensions, $value;
    }

    my $result = $calculate->(@dimensions);
    return $c->render(json => { error => "Result is outside the supported numeric range" }, status => 400)
        unless isfinite($result);

    return $c->render(json => { result => $result });
}

post '/api/area/:shape' => sub { render_calculation(shift, \%areas) };
post '/api/volume/:shape' => sub { render_calculation(shift, \%volumes) };

app->start;
