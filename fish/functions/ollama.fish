function ollama --description 'Run Ollama CLI in the Docker container'
    if isatty stdin; and isatty stdout
        docker exec -it ollama ollama $argv
    else
        docker exec -i ollama ollama $argv
    end
end
