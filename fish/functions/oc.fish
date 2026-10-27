# ~/.config/fish/functions/oc.fish
function oc    --description "Run OpenCode via Docker"
    ~/OllamaFarm/opencode/opencode-docker.sh opencode $argv
end
