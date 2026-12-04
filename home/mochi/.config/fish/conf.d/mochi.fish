# Mochi: the desktop mascot looks "oops" for ~10s when a build or update fails.
# Writes a timestamp to ~/.local/state/mochi/oops; the shell watches that file.
function __mochi_oops --on-event fish_postexec
    set -l st $status
    test $st -eq 0; and return
    # 130 = Ctrl+C: that is not a failure
    test $st -eq 130; and return
    set -l words (string split -n ' ' -- (string trim -- $argv[1]))
    set -l first $words[1]
    # Look through sudo / env prefixes
    if contains -- $first sudo doas env; and set -q words[2]
        set first $words[2]
    end
    if contains -- $first paru pacman yay make cargo npm pnpm git pip
        set -l dir (set -q XDG_STATE_HOME; and echo $XDG_STATE_HOME; or echo $HOME/.local/state)/mochi
        mkdir -p $dir
        date +%s.%N > $dir/oops
    end
end
