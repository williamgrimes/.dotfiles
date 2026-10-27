function h --description 'Hermes CLI inside the container'
    docker exec -it hermes /opt/hermes/.venv/bin/hermes $argv
end
