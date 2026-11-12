function __power_preflight --description "Report likely blockers before a power action (private helper)"
    # Usage: __power_preflight <action> [--verbose]
    # Prints warnings only when something needs attention.
    # Returns 3 when the action is likely to fail or need authentication,
    # 0 otherwise.
    set -l action $argv[1]
    set -l verbose 0
    if set -q argv[2]; and test "$argv[2]" = --verbose
        set verbose 1
    end

    set -l issues 0
    set -l lines

    # --- Other sessions -------------------------------------------------
    set -l other_sessions
    set -l other_users
    set -l me (command id -u)
    set -l me_name (command id -un)

    if command -sq loginctl
        for line in (command loginctl list-sessions --no-legend 2>/dev/null)
            # SESSION UID USER SEAT TTY
            set -l f (string split -n ' ' -- (string trim -- $line))
            if test (count $f) -lt 5; or test "$f[2]" = "$me"
                continue
            end
            set -a other_sessions "$f[3]@$f[5]"
            if not contains -- $f[3] $other_users
                set -a other_users $f[3]
            end
        end
    else if command -sq who
        for line in (command who 2>/dev/null)
            set -l f (string split -n ' ' -- (string trim -- $line))
            if test (count $f) -lt 2; or test "$f[1]" = "$me_name"
                continue
            end
            set -a other_sessions "$f[1]@$f[2]"
            if not contains -- $f[1] $other_users
                set -a other_users $f[1]
            end
        end
    end

    if test (count $other_sessions) -gt 0
        set issues 1
        set -a lines "  ! other sessions: "(string join ', ' -- $other_sessions)
        set -a lines "  ! their running programs will be terminated"
        if test $verbose -eq 1; and command -sq ps
            set -l counts
            for user in $other_users
                set -l n (command ps -u $user --no-headers 2>/dev/null | command wc -l | string trim)
                set -a counts "$user ($n procs)"
            end
            set -a lines "  ! processes they own: "(string join ', ' -- $counts)
        end
    end

    # --- Authorization --------------------------------------------------
    # CanPowerOff/CanReboot is the exact check systemctl performs: it
    # answers yes / no / challenge (auth required) / na (unavailable).
    set -l method
    switch $action
        case poweroff
            set method CanPowerOff
        case reboot
            set method CanReboot
    end

    set -l can ''
    if command -sq busctl
        set can (command busctl call org.freedesktop.login1 /org/freedesktop/login1 \
            org.freedesktop.login1.Manager $method 2>/dev/null \
            | string match -r -- '(yes|no|challenge|na)' | command head -n 1)
    end

    switch "$can"
        case challenge
            set issues 1
            if test (count $other_sessions) -gt 0
                set -a lines "  ! authentication will be required because other users are logged in"
            else
                set -a lines "  ! authentication will be required"
            end
        case no
            set issues 1
            set -a lines "  ! not permitted for this user"
        case na
            set issues 1
            set -a lines "  ! not available on this system"
    end

    # --- Blocking inhibitors --------------------------------------------
    set -l blockers
    set -l delayers
    if command -sq systemd-inhibit
        for line in (command systemd-inhibit --list --no-legend --no-pager 2>/dev/null)
            # WHO UID USER PID COMM WHAT WHY MODE (WHY may contain spaces)
            set -l m (string match -r -- '^(.*)\s+(block|delay)\s*$' -- (string trim -- $line))
            if test (count $m) -lt 3
                continue
            end
            set -l f (string split -n -m 5 ' ' -- $m[2])
            if test (count $f) -lt 6
                continue
            end
            set -l tail (string split -m 1 ' ' -- (string trim -- $f[6]))
            set -l what $tail[1]
            if not string match -q '*shutdown*' -- $what
                continue
            end
            set -l label $f[5]
            set -l why ''
            if set -q tail[2]
                set why $tail[2]
                set label "$f[5] ($why)"
            end
            if test "$m[3]" = block
                set -a blockers $label
            else
                set -a delayers $label
            end
        end
    end

    if test (count $blockers) -gt 0
        set issues 1
        set -a lines "  ! blocking inhibitor: "(string join ', ' -- $blockers)
    end
    if test (count $delayers) -gt 0
        set -a lines "  ! delay inhibitor: "(string join ', ' -- $delayers)
    end

    if test (count $lines) -gt 0
        printf 'Pre-flight check:\n'
        printf '%s\n' $lines
    end

    if test $issues -eq 1
        return 3
    end
    return 0
end
