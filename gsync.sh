#! /usr/bin/env bash
#
# setup:
#  this is optional:
#    git remote add gitlab git@gitlab.com:e40/bink.git
# empire:
#  git remote add local figit:/repo/users/git.layer/bink

set -ue -o pipefail

prog="$(basename "$0")"

function errordie {
    [ "${*-}" ] && echo "$prog: $*" 1>&2
    exit 1
}

function d {
    echo "+ $*"
    "$@"
}

git remote get-url local &> /dev/null || errordie local remote not defined
git remote get-url origin &> /dev/null || errordie local remote not defined

origin=$(git remote get-url origin)
local=$(git remote get-url local)

repo=$(basename "$(git rev-parse --show-toplevel)")

[[ $local =~ ^git:/ ]] || errordie local remote is not local
[[ $origin =~ github ]] || errordie origin remote is not to github

{
    # update/rebase on origin
    d git pull -r

    if [ "$(hostname -s)" = "gremlin" ]; then
        if [ "$repo" = "bink" ]; then
            d ssh quadra "cd /acl/layer/bink && git pull -r"
        fi
        if [ "$repo" = "layer.bin" ]; then
            d ssh quadra "cd /acl/layer/layer.bin && git pull -r"
        fi
    fi

    # update other remotes
    d git remote update

    # If the rebase fails, then the script will stop, so this is safe
    d git rebase local/master

    d git push origin master

    d git push local master

    if git remote get-url gitlab &> /dev/null; then
        d git push gitlab master
    fi

    # Only remove the /net/$host prefix is $PWD doesn't have it
    if [[ $HOME =~ /net/[a-zA-Z0-9]+(/.*) ]]; then
        temp=${BASH_REMATCH[1]}
        if [[ ! $PWD =~ ^/net ]]; then
            home=$temp
        else
            home=$HOME
        fi
    else
        home=$HOME
    fi

    d onall -i -d ${PWD##$home/} git pull -r

    exit 0
}
