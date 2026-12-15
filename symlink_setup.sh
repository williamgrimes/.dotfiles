#!/bin/bash
: '
This script sets up dotfiles configuration, either locally or remotely.

It first checks if the --local, or --remote flag is passed as a command-line argument.
It configures remote dotfiles by calling the backup_and_link function with a set of remote dotfiles.
If the flag is not passed, it first backs up the existing kitty, fish, and yazi config directories,
then replaces them with symlinks to the dotfiles versions, and finally creates symlinks for
a set of local dotfiles and the emacs configuration directory.

The script uses a WAIT_TIME variable to sleep for 10 seconds before configuring the dotfiles.
'


WAIT_TIME="10s"

backup_and_link() {
    : '
    This function takes in a file name as an argument, checks if it exists in the home directory,
    creates a backup with a timestamp in the format of YYYYMMDDHHSS,
    and then creates a symbolic link from the specified dotfiles directory to the home directory.

    If the file name includes a `.remote` suffix this is dropped in the linked file.
    '

    FILE=$1

    remove_remote_suffix() {
        local FILE="$1"
        local SUBSTRING=".remote"
        if [[ "${FILE}" == *"$SUBSTRING" ]]; then
          echo "${FILE%$SUBSTRING}"
        else
          echo "${FILE}"
        fi
    }

    FILE_DROP_REMOTE=$(remove_remote_suffix "$FILE")


    if [ -f ~/$FILE_DROP_REMOTE ]; then
        TIMESTAMP=$(date +%Y%m%d%H%M%S)
        BACKUP_FILE="${FILE_DROP_REMOTE}_backup_${TIMESTAMP}"

        echo "${FILE_DROP_REMOTE} exists, creating a backup file ${BACKUP_FILE}"
        mv ~/$FILE_DROP_REMOTE ~/$BACKUP_FILE
    fi


    echo "Creating a symlink for ${FILE}"
    ln -s ~/.dotfiles/$FILE ~/$FILE_DROP_REMOTE
}

backup_and_link_dir() {
    : '
    This function takes in a home directory path as an argument, checks if it exists,
    creates a backup with a timestamp in the format of YYYYMMDDHHSS,
    and then creates a symbolic link from the specified dotfiles directory to that path.
    '

    TARGET=$1
    SOURCE=$2

    if [ -e ~/$TARGET ]; then
        TIMESTAMP=$(date +%Y%m%d%H%M%S)
        BACKUP_PATH="~/${TARGET}_backup_${TIMESTAMP}"

        echo "~/${TARGET} exists, creating a backup directory ${BACKUP_PATH}"
        mv ~/${TARGET} ${BACKUP_PATH}
    fi

    mkdir -p $(dirname ~/${TARGET})
    echo "Creating a symlink for ./${TARGET}"
    ln -s ${SOURCE} ~/${TARGET}
}

if [ "$1" == "--local" ]; then

    echo "**LOCAL DOTFILES**"
    echo "Sleep for ${WAIT_TIME} seconds before continuing."

    sleep $WAIT_TIME

    backup_and_link_dir ".config/kitty" "~/.dotfiles/kitty"
    backup_and_link_dir ".config/fish" "~/.dotfiles/fish"
    backup_and_link_dir ".config/yazi" "~/.dotfiles/yazi"
    # ~/.local/bin is deliberately not linked: configs reference ~/.dotfiles/bin
    # directly, and installer-managed binaries (uv, uvx) live in ~/.local/bin.

    backup_and_link ".gitconfig"
    backup_and_link ".tmux.conf"
    backup_and_link ".vimrc"

    echo "Creating a symlink for ~/.emacs.d/"
    ln -s ~/.dotfiles/emacs ~/.emacs.d/

elif [ "$1" == "--remote" ]; then
    echo "**REMOTE DOTFILES**"
    echo "Sleep for ${WAIT_TIME} seconds before continuing."

    sleep $WAIT_TIME

    backup_and_link ".bashrc.remote"
    backup_and_link ".aliasrc.remote"
    backup_and_link ".tmux.conf.remote"
    backup_and_link ".vimrc"

else
    echo "Invalid argument. Please specify either --local or --remote."
fi
