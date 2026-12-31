#!/usr/bin/perl
# Calls one of DockMagic's tools (dm_guide, dm_build, ...) from the shell and prints its answer.
#
# DockMagic.app contains a small helper that speaks MCP over standard input and output. This script starts it,
# calls one tool and stops it again, so nothing has to be added to an agent's MCP settings. It uses only the
# Perl that comes with macOS: no Node, Python, Homebrew or Xcode.
#
#   dockmagic.pl                              list the tools
#   dockmagic.pl help <tool>                  what a tool does and takes
#   dockmagic.pl <tool> [name=value ...]      call a tool
#   dockmagic.pl <tool> '{"name": "value"}'   the same, with the arguments as JSON ("-" reads the JSON from stdin)
#
# name=@path takes the value from a file. answer="..." passes the option the PERSON chose for the question the
# tool asked before. Exit codes: 0 done, 1 the tool reported an error, 2 wrong usage, 3 DockMagic isn't available,
# 4 the person has to answer a question first.
use strict;
use warnings;
use utf8;
use Encode qw(decode_utf8 encode_utf8);
use File::Basename qw(dirname);
use IPC::Open2 qw(open2);
use JSON::PP ();
use MIME::Base64 qw(decode_base64);

$| = 1;
binmode STDOUT, ':raw';
my $json   = JSON::PP->new->utf8->canonical->allow_nonref;
my $pretty = JSON::PP->new->utf8->canonical->allow_nonref->pretty->indent_length(1);

sub say_out { print encode_utf8($_[0]), "\n" }
sub stop    { my ($code, $text) = @_; print STDERR encode_utf8($text), "\n"; exit $code }

# --- Where DockMagic's helper is ---------------------------------------------------------------------------------

my $DOWNLOAD = 'https://dockmagic.app/download';

sub find_helper {
    my $home = $ENV{HOME} || (getpwuid($<))[7];
    return $ENV{DOCKMAGIC_HELPER} if $ENV{DOCKMAGIC_HELPER} && -x $ENV{DOCKMAGIC_HELPER};
    # DockMagic keeps this link pointed at the helper inside the app, wherever the app is.
    my $link = "$home/.dockmagic/mcp";
    return $link if -x $link;
    my @apps = grep { -d $_ } ('/Applications/DockMagic.app', "$home/Applications/DockMagic.app");
    if (!@apps && open my $found, '-|', '/usr/bin/mdfind', "kMDItemCFBundleIdentifier == 'com.dockmagic.app'") {
        @apps = map { decode_utf8($_) } grep { chomp; -d $_ } <$found>;
        close $found;
    }
    for my $app (@apps) {
        my $helper = encode_utf8($app) . '/Contents/Helpers/dm-mcp';
        return $helper if -x $helper;
    }
    stop(3, "DockMagic is installed ($apps[0]), but this version can't build Widgets yet. Ask the user to update it to 1.7 or later: "
          . "in DockMagic's Settings, or from $DOWNLOAD") if @apps;
    stop(3, "DockMagic isn't installed on this Mac. The user can get it from $DOWNLOAD, open it once and then ask you again.");
}

# --- A private folder for pictures and for what the person refused -------------------------------------------------

sub private_dir {
    chomp(my $base = `/usr/bin/getconf DARWIN_USER_TEMP_DIR` || '');
    $base = $ENV{TMPDIR} || '/tmp' unless $base && -d $base && -w $base;
    $base =~ s{/+$}{};
    my $dir = "$base/dockmagic-skill-$<";
    mkdir $dir, 0700;
    my @info = lstat $dir;
    stop(3, "Can't use $dir") unless @info && -d _ && !-l $dir && $info[4] == $<;
    return $dir;
}

my $pictures = 0;

sub save_picture {
    my ($tool, $base64) = @_;
    my $dir = private_dir();
    # Only the newest pictures are of any use.
    my @old = sort { (stat $b)[9] <=> (stat $a)[9] } grep { -f $_ } glob("$dir/*.png");
    unlink @old[19 .. $#old] if @old > 19;
    my $path = sprintf '%s/%s-%d-%d.png', $dir, $tool, time, $$ * 100 + ++$pictures;
    open my $file, '>:raw', $path or stop(1, "Can't write $path: $!");
    print $file decode_base64($base64);
    close $file;
    return $path;
}

# A build asks for the permissions a Widget declares. Over MCP, the helper remembers for the session which ones the
# person refused; here every call is a session of its own, so the refusals are remembered in a file for a while.
# Only a refusal is ever remembered: nothing is approved without the person's answer to that very question.
my $REFUSALS_LAST = 2 * 60 * 60;

sub refusals_file { private_dir() . '/refused.json' }

sub refusals {
    open my $file, '<:raw', refusals_file() or return {};
    local $/;
    my $all = eval { $json->decode(<$file>) };
    return {} unless ref $all eq 'HASH';
    return { map { $_ => $all->{$_} } grep { time - $all->{$_} < $REFUSALS_LAST } keys %$all };
}

# The permissions a question lists ("• Title: why"), each with the App and folder it is about.
sub permissions_in {
    my ($message) = @_;
    my ($app) = split /\n/, $message, 2;
    return map { "$app\n$_" } $message =~ /^\x{2022} ([^\n]+)$/mg;
}

sub remember_refusal {
    my $all = refusals();
    $all->{$_} = time for permissions_in($_[0]);
    my $path = refusals_file();
    open my $file, '>:raw', "$path.$$" or return;
    print $file $json->encode($all);
    close $file;
    rename "$path.$$", $path;
}

sub was_refused {
    my @asked = permissions_in($_[0]) or return 0;
    my $all = refusals();
    return !grep { !$all->{$_} } @asked;
}

# --- Talking to the helper ---------------------------------------------------------------------------------------

my ($to, $from, $pid);
my $next_id = 0;
my @answers;     # what the person chose, as the agent passed it
my $tool = '';

sub client_name {
    # DockMagic shows which agent is at work; it knows them by these names.
    return 'claude-code' if $ENV{CLAUDECODE};
    return 'codex' if grep { /^CODEX_/ } keys %ENV;
    return 'dockmagic-skill';
}

sub start {
    my $helper = find_helper();
    $SIG{PIPE} = 'IGNORE';
    $pid = eval { open2($from, $to, $helper) } or stop(3, "DockMagic's helper didn't start: $@");
    binmode $_, ':raw' for $from, $to;
    request('initialize', { protocolVersion => '2025-06-18', capabilities => { elicitation => {} },
                            clientInfo => { name => client_name(), version => 'skill' } });
    send_line({ jsonrpc => '2.0', method => 'notifications/initialized' });
}

sub finish { close $to if $to; waitpid $pid, 0 if $pid; $pid = undef }

sub send_line { print {$to} $json->encode($_[0]), "\n"; $to->flush }

sub request {
    my ($method, $params) = @_;
    my $id = ++$next_id;
    send_line({ jsonrpc => '2.0', id => $id, method => $method, params => $params || {} });
    while (defined(my $line = <$from>)) {
        my $message = eval { $json->decode($line) } or next;
        if (($message->{method} || '') eq 'elicitation/create') { answer_question($message); next }
        next unless defined $message->{id} && !defined $message->{method} && $message->{id} eq $id;
        stop(1, "DockMagic's helper: $message->{error}{message}") if $message->{error};
        return $message->{result};
    }
    stop(3, "DockMagic's helper stopped before it answered.");
}

sub plain {
    my $text = lc shift;
    $text =~ s/\x{2019}/'/g;
    $text =~ s/^\s+|\s+$//g;
    return $text;
}

# The helper asks the person something. The answer is the one the agent brought along; without one the helper is told
# that no form can be shown, and it hands the question to the agent instead ("ask_user").
sub answer_question {
    my ($message) = @_;
    my $params  = $message->{params};
    my $options = $params->{requestedSchema}{properties}{choice}{enum} || [];
    my $choice;
    ANSWER: for my $i (0 .. $#answers) {
        for my $option (@$options) {
            next unless plain($option) eq plain($answers[$i]);
            $choice = $option;
            splice @answers, $i, 1;
            last ANSWER;
        }
    }
    my $building = $tool eq 'dm_build' || $tool eq 'dm_undo';
    if (defined $choice) {
        # Anything but the first option ("Allow ...") leaves at least one of the permissions refused. The ones the
        # person did allow are never asked for again, so remembering the whole list is enough.
        remember_refusal($params->{message}) if $building && $choice ne $options->[0];
    } elsif ($building && was_refused($params->{message})) {
        $choice = $options->[-1];
    }
    send_line(defined $choice
        ? { jsonrpc => '2.0', id => $message->{id}, result => { action => 'accept', content => { choice => $choice } } }
        : { jsonrpc => '2.0', id => $message->{id}, error => { code => -32601, message => 'no form here' } });
}

# --- Arguments ---------------------------------------------------------------------------------------------------

sub read_file {
    my ($path) = @_;
    open my $file, '<:raw', $path or stop(2, "Can't read $path: $!");
    local $/;
    my $text = <$file>;
    return defined $text ? $text : '';
}

sub arguments {
    my ($schema, @given) = @_;
    my $props = $schema->{properties} || {};
    my %args;
    for my $item (@given) {
        if ($item eq '-' || $item =~ /^\s*\{/) {
            my $text = $item eq '-' ? do { local $/; <STDIN> } : $item;
            my $object = eval { $json->decode(defined $text ? $text : '') };
            stop(2, 'The arguments are not a JSON object: ' . ($@ || 'something else')) unless ref $object eq 'HASH';
            %args = (%args, %$object);
            next;
        }
        my ($name, $value) = $item =~ /^([A-Za-z_]+)=(.*)$/s
            or stop(2, "Write arguments as name=value or as one JSON object, not: " . decode_utf8($item));
        $value = read_file($1) if $value =~ /^\@(.+)$/s;
        my $type = ($props->{$name} || {})->{type} || 'string';
        if ($type eq 'string') { $value = decode_utf8($value) }
        elsif ($type eq 'array' && $value !~ /^\s*\[/) { $value = [@{ $args{$name} || [] }, decode_utf8($value)] }
        else {
            my $parsed = eval { $json->decode($value) };
            stop(2, "$name takes a JSON value ($type)") if $@;
            $value = $parsed;
        }
        if ($name eq 'answer') { push @answers, $value } else { $args{$name} = $value }
    }
    push @answers, delete $args{answer} if defined $args{answer};
    for my $name (sort keys %args) {
        stop(2, "$tool has no argument “$name”. It takes: " . (join(', ', sort keys %$props) || 'nothing')) unless $props->{$name};
    }
    my @missing = grep { !defined $args{$_} } @{ $schema->{required} || [] };
    stop(2, "$tool also needs: " . join(', ', @missing)) if @missing;
    return \%args;
}

sub describe {
    my ($entry) = @_;
    my $schema = $entry->{inputSchema};
    my %required = map { $_ => 1 } @{ $schema->{required} || [] };
    say_out("$entry->{name}: $entry->{description}");
    for my $name (sort { ($required{$b} || 0) <=> ($required{$a} || 0) || $a cmp $b } keys %{ $schema->{properties} }) {
        my %about = %{ $schema->{properties}{$name} };
        my $type  = delete $about{type};
        my $words = delete $about{description};
        my $line  = "  $name ($type" . ($required{$name} ? ', required' : '') . ')';
        $line .= ' one of: ' . join(', ', @{ delete $about{enum} }) if $about{enum};
        $line .= ": $words" if $words;
        $line .= " " . decode_utf8($json->encode(\%about)) if %about;
        say_out($line);
    }
}

# --- Main --------------------------------------------------------------------------------------------------------

my @args = @ARGV;
my $first = @args ? shift @args : 'tools';
my $wants_help = $first =~ /^(help|--help|-h)$/;
if ($wants_help) { $first = @args ? shift @args : 'tools' }
elsif (@args && $args[0] =~ /^(help|--help|-h)$/) { $wants_help = 1 }

start();
my @tools = @{ request('tools/list')->{tools} || [] };
if ($first eq 'tools') {
    say_out("$_->{name}(" . join(', ', @{ $_->{inputSchema}{required} || [] }) . "): $_->{title}") for @tools;
    say_out("\nhelp <tool> says what one does and takes.");
    finish();
    exit 0;
}
$tool = $first =~ /^dm_/ ? $first : "dm_$first";
my ($entry) = grep { $_->{name} eq $tool } @tools
    or stop(2, "DockMagic has no tool “$tool”. It has: " . join(', ', map { $_->{name} } @tools));
if ($wants_help) { describe($entry); finish(); exit 0 }

my $result = request('tools/call', { name => $tool, arguments => arguments($entry->{inputSchema}, @args) });
finish();

my ($asked, $blocked) = (0, 0);
for my $part (@{ $result->{content} || [] }) {
    if ($part->{type} eq 'image') { say_out('Picture (open it and look): ' . save_picture($tool, $part->{data})); next }
    my $text = $part->{text};
    my $data = eval { $json->decode(encode_utf8($text)) };
    if (ref $data) {
        $asked ||= $text =~ /"ask_user"\s*:/;
        $text = decode_utf8($pretty->encode($data));
        $text =~ s/\s+$//;
    }
    $blocked ||= $result->{isError} && $text =~ /connect errno 1:/;
    say_out($text);
}
if ($asked) {
    say_out("\nTHE USER HAS TO ANSWER FIRST. Show them the question and its options in chat, wait for their choice, then run the same "
          . "command again with answer=\"<the option they chose, word for word>\".");
    exit 4;
}
say_out("\nThis command ran in a sandbox that keeps it from reaching DockMagic; DockMagic itself may well be open. "
      . "Run the same command outside the sandbox.") if $blocked;
exit($result->{isError} ? 1 : 0);
