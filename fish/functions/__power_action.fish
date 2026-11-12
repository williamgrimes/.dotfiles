function __power_action --description "Countdown, then run a power action (private helper)"
    # Called by poweroff/reboot: __power_action <action> [SECONDS] [OPTIONS]
    if test (count $argv) -lt 1
        printf '__power_action: missing action\n' >&2
        return 2
    end
    set -l action $argv[1]
    set -e argv[1]

    set -l verb
    set -l gerund
    switch $action
        case poweroff
            set verb "Power off"
            set gerund "Powering off"
        case reboot
            set verb Reboot
            set gerund Rebooting
        case '*'
            printf '__power_action: unknown action: %s\n' $action >&2
            return 2
    end

    argparse -n $action h/help n/now d/dry-run f/force v/verbose -- $argv
    or return 2

    if set -q _flag_help
        printf '%s\n' \
            "Usage: $action [SECONDS] [OPTIONS]" \
            "" \
            "$verb after a countdown (default: 10 seconds)." \
            "" \
            "Options:" \
            "  -n, --now       skip the countdown" \
            "  -d, --dry-run   run the countdown but do nothing" \
            "  -f, --force     skip the pre-flight checks and their prompt" \
            "  -v, --verbose   also list other users' process counts" \
            "  -h, --help      show this help" \
            "" \
            "Before the countdown, other sessions, blocking inhibitors and the" \
            "shutdown authorization are checked. If anything needs attention you" \
            "are asked before the countdown starts; without a terminal the command" \
            "aborts instead, unless --force is given."
        return 0
    end

    set -l delay 10
    if set -q argv[1]
        set delay $argv[1]
    end
    if set -q argv[2]
        printf '%s: too many arguments\n' $action >&2
        return 2
    end
    if not string match -qr '^[0-9]+$' -- $delay
        printf '%s: delay must be a whole number of seconds (got %s)\n' $action $delay >&2
        return 2
    end
    if set -q _flag_now
        set delay 0
    end

    # Colour only when stdout is a terminal.
    set -l reset ''
    set -l bold ''
    set -l dim ''
    set -l accent ''
    set -l is_tty 0
    if test -t 1
        set is_tty 1
        set reset (set_color normal)
        set bold (set_color --bold)
        set dim (set_color brblack)
        set accent (set_color --bold yellow)
    end

    # Pre-flight checks run before the countdown so a refusal or an
    # authentication prompt does not show up after the wait.
    if not set -q _flag_force
        set -l preflight_args
        if set -q _flag_verbose
            set preflight_args --verbose
        end
        __power_preflight $action $preflight_args
        if test $status -eq 3; and not set -q _flag_dry_run
            if test -t 0
                printf '%sContinue anyway?%s [y/N] ' "$accent" "$reset"
                read -l -P '' answer
                if not string match -qi -- 'y*' $answer
                    printf '%sAborted.%s\n' "$accent" "$reset"
                    return 1
                end
            else
                printf '%s: pre-flight check found problems; use --force to proceed\n' $action >&2
                return 1
            end
        end
    end

    # Any-key cancel. fish's own `read` has no timeout, so read one byte
    # straight from the terminal in cbreak mode: stty's VTIME (min 0 time 10)
    # makes the read return after one second, or immediately on a keypress.
    set -l can_cancel 0
    set -l tty_modes ''
    if test -t 0; and command -sq stty; and command -sq od
        if set -l saved (command stty -g)
            set tty_modes $saved
            set can_cancel 1
        end
    end

    if test $delay -gt 0
        set -l width 100
        set -l hint ''
        if test $can_cancel -eq 1
            set hint ' (press any key to cancel)'
        end
        printf '%s%s%s in %s%ss%s%s%s\n' \
            "$accent" "$gerund" "$reset" "$bold" "$delay" "$reset" "$dim" "$hint$reset"

        for i in (seq $delay -1 1)
            set -l elapsed (math "$delay - $i + 1")
            set -l filled (math -s0 "ceil($width * $elapsed / $delay)")
            set -l empty (math -s0 "$width - $filled")
            set -l bar (string repeat -n $filled '█')
            set -l empty_bar ''
            if test $empty -gt 0
                set empty_bar (string repeat -n $empty '░')
            end

            if test $is_tty -eq 1
                printf '\r  %s%s%s%s%s  %s%2ds%s ' \
                    "$accent" "$bar" "$reset" "$dim" "$empty_bar" "$bold" "$i" "$reset"
            end

            if test $can_cancel -eq 1
                if command stty -echo -icanon min 0 time 10 2>/dev/null
                    set -l key (command od -An -tx1 -N1 2>/dev/null)
                    if test -n "$key"
                        # drain the rest of a multi-byte key (arrows, UTF-8)
                        command stty -icanon min 0 time 0 2>/dev/null
                        command od -An -tx1 -N16 >/dev/null 2>&1
                    end
                    command stty $tty_modes 2>/dev/null
                    if test -n "$key"
                        if test $is_tty -eq 1
                            printf '\r\033[K'
                        end
                        printf '%sCancelled.%s\n' "$accent" "$reset"
                        return 1
                    end
                else
                    # cbreak mode is unavailable: fall back to a plain wait
                    set can_cancel 0
                    sleep 1
                end
            else
                sleep 1
            end
        end
        if test $is_tty -eq 1
            printf '\r\033[K'
        end
    end

    if set -q _flag_dry_run
        printf '%sDry run%s: would %s now.\n' "$accent" "$reset" (string lower -- $verb)
        return 0
    end

    printf '%s%s now.%s\n' "$accent" "$gerund" "$reset"
    if command -sq $action
        command $action
    else if command -sq systemctl
        command systemctl $action
    else if command -sq loginctl
        command loginctl $action
    else
        printf '%s: found no %s, systemctl, or loginctl command\n' $action $action >&2
        return 1
    end
end
