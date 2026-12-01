function oc --description "Run OpenCode"
    if test -x "$HOME/.opencode/bin/opencode"
        "$HOME/.opencode/bin/opencode" $argv
    else
        "$HOME/OllamaFarm/opencode/opencode-docker.sh" $argv
    end
end
