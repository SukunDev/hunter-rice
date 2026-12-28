# RISE · Sunbreak — fish. ~/.config/fish/conf.d/rise.fish links here (`rice start`).
# The Guild Card (fastfetch) is about 70 columns wide. In a narrower window its lines wrapped around the crest, so there
# the crest goes on top. A window that shrinks or grows while the card is still the last thing in it (a second terminal
# opens beside it) gets the card drawn again; after your first command it is left alone.
status is-interactive; or exit
type -q fastfetch; or exit

function __rise_card_shape
    test "$COLUMNS" -lt 72; and echo narrow; or echo wide
end

function fastfetch --wraps fastfetch
    # with arguments, into a pipe or with another terminal's logo: fastfetch as it is
    if test (count $argv) -gt 0; or not isatty stdout
        command fastfetch $argv
        return
    end
    set -l shape (__rise_card_shape)
    set -q __rise_fresh; and set -g __rise_card $shape
    if test $shape = narrow
        command fastfetch --logo-position top --logo-padding-left 8 --logo-padding-top 1
    else
        command fastfetch
    end
end

# only the greeting is ever drawn again: from the first command on the window holds your output
set -g __rise_fresh 1
function __rise_card_done --on-event fish_preexec
    set -e __rise_fresh __rise_card
    functions -e __rise_card_done __rise_card_refit
end

function __rise_card_refit --on-signal WINCH
    set -q __rise_card; or return
    test (__rise_card_shape) = $__rise_card; and return
    clear
    fastfetch
    echo # the repaint climbs one line: the prompt has two
    commandline -f repaint
end
