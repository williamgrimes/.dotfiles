function bat_auto
    # Read GNOME scheme directly via dconf to avoid D-Bus window spawning in tmux
    set -l scheme (dconf read /org/gnome/desktop/interface/color-scheme 2>/dev/null)
    set -l pager "less -R -K -Q"

    if string match -q "*prefer-dark*" "$scheme"
        set -l theme "Dracula"
        command batcat --theme=$theme --paging=always --pager=$pager $argv
    else
        set -l theme "GitHub"
        command batcat --theme=$theme --paging=always --pager=$pager $argv
    end
end
