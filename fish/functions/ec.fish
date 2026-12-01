function ec --wraps emacsclient --description 'Attach to Emacs in tmux and name the window emacs'
    set -l win ''

    if set -q TMUX
        set win (tmux display-message -p '#{window_id}')
        tmux rename-window -t $win emacs
    end

    command emacsclient -t $argv
    set -l result $status

    if test -n "$win"
        # Renaming a window disables automatic-rename; restore it on exit.
        tmux set-window-option -t $win automatic-rename on
    end

    return $result
end
