# ~/.config/fish/functions/opencode.fish
function opencode    --description "Run OpenCode via Docker"
    ~/OllamaFarm/opencode/opencode-docker.sh opencode $argv
end
