set fish_greeting ""

################################################################################
# fish setup
################################################################################
#  sudo apt install fish

################################################################################
# prompt https://github.com/fish-shell/fish-shell/blob/master/share/functions/fish_prompt.fish
################################################################################
# also choose colors with fish_config
function fish_prompt -d 'Write out the prompt'
    set -l last_pipestatus $pipestatus
    set -l last_status $status
    set -l normal (set_color normal)

    if set -q VIRTUAL_ENV
        echo -n -s "(" (basename "$VIRTUAL_ENV") ")" (set_color normal) " "
    end

    # Write pipestatus
    set -l prompt_status (__fish_print_pipestatus " [" "]" "|" (set_color $fish_color_status) (set_color --bold $fish_color_status) $last_pipestatus)

    echo -n -s $normal "["(date "+%H:%M:%S")"]" (set_color 5E81AC)  "[$USER]"(set_color 81A1C1) "["(prompt_hostname)"] " (set_color D08770) (prompt_pwd) $normal (fish_vcs_prompt) $normal $prompt_status $suffix " "
end

################################################################################
# EDITORS
################################################################################
set -gx EDITOR "vim"
set -gx VISUAL "vim"

################################################################################
# aliases
################################################################################
alias less='bat_auto'
alias c='clear'
alias r='reset'
alias q='exit'

alias mv='mv -i'

alias x="exit"

alias ..="cd .."
alias ...='cd ../..'
alias ....='cd ../../..'
alias lll='ls -lha'
alias rm='rm -I'

alias install='sudo apt install'
alias update='sudo apt update'
alias upgrade='sudo apt upgrade'

alias vdd='vd $1 --csv-delimieter="|"'

alias weather='curl wttr.in/uzes'
alias speedtest='curl -s https://raw.githubusercontent.com/sivel/speedtest-cli/master/speedtest.py | python3 -'

alias y='yazi'

################################################################################
# zoxide - https://github.com/ajeetdsouza/zoxide
# Track the NAS mount point itself, but never its contents (slow filesystem);
# keep $HOME - setting this replaces zoxide's default exclusion.
################################################################################
set -gx _ZO_EXCLUDE_DIRS "$HOME:/mnt/nas/*"
set -gx _ZO_ECHO 1
zoxide init fish | source

################################################################################
# SYSTEM SERVICES
################################################################################
alias services-running='systemctl list-units --type=service --state=running'
alias services-failed='systemctl --failed'

function services-log --argument serv n
    journalctl --lines=$n -f -u $serv -o cat
end
