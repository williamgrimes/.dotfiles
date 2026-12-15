# pennyroyal — control the Penny Royal model server (SGLang, :8001).
#
# Part of the dotfiles fish config: symlink_setup.sh links ~/.config/fish to
# ~/.dotfiles/fish, so the function is available in every new shell.

function pennyroyal --description 'Penny Royal model server: up | down | restart | logs | status'
    set -l dir "$HOME/OllamaFarm/pennyroyal"
    set -l dc docker compose --project-directory $dir
    set -l sub $argv[1]
    set -l rest $argv[2..-1]

    switch $sub
        case up
            $dc up -d
            and $dc logs -f
        case down
            $dc down
        case restart
            $dc restart
        case logs
            $dc logs -f $rest
        case status
            $dc ps
            printf 'health: '
            if command curl -fsS --max-time 3 http://127.0.0.1:8001/health >/dev/null 2>&1
                echo "READY (http://127.0.0.1:8001/v1)"
            else
                echo "not answering on :8001 (starting? first boot takes 10-30 min)"
            end
        case pull
            $dc pull
        case '' help
            echo "usage: pennyroyal up|down|restart|logs [N]|status|pull"
            echo "  up       compose up -d, then follow logs (Ctrl-C stops tailing, not the server)"
            echo "  down     stop and remove the container (caches under /srv are untouched)"
            echo "  restart  re-run startup, keeping caches"
            echo "  logs     follow logs; 'pennyroyal logs 200' tails the last 200 lines"
            echo "  status   container state + /health probe"
            echo "  pull     pull the pinned image"
    end
end
