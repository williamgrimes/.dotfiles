function hm --description "Hermes CLI in the OllamaFarm container"
    # Compose v2 if available, otherwise fall back to the v1 binary.
    set -l compose docker-compose -f $HOME/OllamaFarm/docker-compose.yml
    if docker compose version >/dev/null 2>&1
        set compose docker compose -f $HOME/OllamaFarm/docker-compose.yml
    end

    # No PTY when stdin/stdout isn't a terminal (pipes, scripts, cron).
    set -l tty
    if not test -t 0; or not test -t 1
        set tty -T
    end

    # `hm sh` (or bash/ash/zsh) gives a shell instead of the hermes binary.
    set -l bin hermes
    if set -q argv[1]; and contains -- $argv[1] sh bash ash zsh
        set bin $argv[1]
        set -e argv[1]
    end

    # Name this tmux window `hm` while it runs, then put it back.
    # Hermes has no per-directory session, so unlike `oc/<dir>` there is no
    # directory in the name. `rename-window` also turns automatic-rename off
    # for the window, so restore that option too.
    set -l name hm
    set -l orig_name
    set -l orig_auto
    if set -q TMUX; and set -q TMUX_PANE
        set orig_name (tmux display-message -p -t $TMUX_PANE '#{window_name}' 2>/dev/null)
        set orig_auto (tmux show-options -wAqv -t $TMUX_PANE automatic-rename 2>/dev/null)
        tmux rename-window -t $TMUX_PANE $name 2>/dev/null
    end

    if docker inspect -f '{{.State.Running}}' hermes 2>/dev/null | string match -q true
        $compose exec $tty hermes $bin $argv
    else
        # Stack down: one-shot container with the same volume and env.
        $compose run --rm $tty --no-deps --entrypoint $bin hermes $argv
    end
    set -l rc $status

    if test -n "$orig_name"
        tmux rename-window -t $TMUX_PANE $orig_name 2>/dev/null
        if test -n "$orig_auto"
            tmux set-option -w -t $TMUX_PANE automatic-rename $orig_auto 2>/dev/null
        end
    end

    return $rc
end
