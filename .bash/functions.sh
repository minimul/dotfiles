function ts {
  args=$@
  tmux send-keys -t right "$args" C-m
}

# nts : "Note to self"
function nts {
  args=$@
  ~/scripts/note_to_self.rb "$args"
}

function ntc {
  args=$@
  ~/scripts/note_to_self.rb -t cpelczarski@gmail.com "$args"
}

function gdd {
  arg1=$([ -z "$1" ] && echo 1 || echo $1)
  arg2=$([ -z "$2" ] && echo $2 || echo "--diff-filter=A")
  cmd="git diff $arg2 HEAD~$arg1..HEAD"
  echo $cmd
  eval $cmd
}

function gdl {
  if [ -z "$1" ]
  then
    back_commits=1
  else
    back_commits=$1
  fi
  if [ -z "$2" ]
  then
    new=
  else
    new=--diff-filter=A
  fi
  cmd="git diff --name-only $new HEAD~$back_commits..HEAD"
  echo $cmd
  eval $cmd
}

function bs() {
  ag "$1" $(bundle show --paths)
}

function lastdl() {
  ls -alt ~/Downloads | head -n ${1:-10}
}

pbcopy() {
  if [[ -n ${WAYLAND_DISPLAY:-} ]] && command -v wl-copy >/dev/null 2>&1; then
    wl-copy
  elif [[ -n ${DISPLAY:-} ]] && command -v xclip >/dev/null 2>&1; then
    xclip -selection clipboard
  else
    printf '\033]52;c;%s\a' "$(base64 | tr -d '\r\n')" > /dev/tty
  fi
}

function dkconsole {
  dkinputrc inputrc /home/rails
  dkinputrc irbrc /home/rails
  docker compose exec \
  -e RAILS_ENV=${1:-development} \
  -e INPUTRC=/home/rails/.inputrc \
  -e IRBRC=/home/rails/.irbrc \
  rails bin/rails console

}

function dkinputrc {
  docker compose cp $HOME/oss/dotfiles/.${1:-inputrc} rails:${2:-/home}
}

function dotcp {
  [[ $1 ]] || return "You must supply the local file to be copied"
  docker compose cp $HOME/oss/dotfiles/$1 ${2:-rails}:${3:-/home}
}

function dkvimrc {
  service=${1:-rails}
  destdir=${2:-/home/rails}
  docker compose exec $service bash -c "echo 'export EDITOR=vim' >> $destdir/.bashrc"
  docker compose exec $service bash -c "echo 'set -o vi' >> $destdir/.bashrc"
  dotcp vimrc-slim $service $destdir/.vimrc
}

function dk-ip {
  docker inspect -f '{{range.NetworkSettings.Networks}}{{.IPAddress}}{{end}}' $@
}

function dk-db-ip {
  current_dir=${PWD##*/}
  current_dir=${current_dir:-/}
  container_name=$current_dir-db-1
  dk-ip $container_name
}

function remindme {
  # decimals supported in first/sleep arg
  sleep ${1}m
  shift 1
  yad --text="$*"
}

function generatehex {
  ruby -rsecurerandom -e "puts SecureRandom.hex(${1:-12})"
}

function stop-watch {
  start=$(date +%s)
  while true; do
    time="$(($(date +%s) - $start))"
    printf '%s\r' "$(date -u -d "@$time" +%H:%M:%S)"
  done
}

touchp() {
  mkdir -p "$(dirname "$1")" && touch "$1"
}

touchpv() {
  touchp "$1" && nvim "$1"
}

decrypt() {
  gpg -d -o "${1%.*}" "$1" && echo "Decrypted to: ${1%.*}"
}

local_branches_that_are_prs() {
  for b in $(git for-each-ref --format='%(refname:short)' refs/heads/); do
    pr=$(gh pr list --head "$b" --state open --json number,url,title \
          --jq '.[0] | select(.number) | "#\(.number)  \(.title)  \(.url)"')
    [ -n "$pr" ] && echo "$b  ->  $pr"
  done
}

pi-work() {
  local model="google/gemini-4-neon"

  pi-jail -- \
    --api-key "$(cat "$HOME/.pi/agent/work-openrouter")" \
    --provider openrouter \
    --model "$model" \
    --thinking medium \
    --session-dir "$HOME/.pi/agent/sessions-work" \
    "$@" # "$@" forwards all arguments exactly as supplied
}

# Copy the newest file to the current dir (or a subdirectory),
# and put the destination path on the clipboard.
lastdc() {
  local f dir dest source="$HOME/Downloads"

  case "${1:-}" in
    -s|--screenshots)
      source="$HOME/Pictures/Screenshots"
      shift
      ;;
  esac

  f=$(ls -t "$source/" | head -n 1)
  [ -n "$f" ] || { echo "$source is empty" >&2; return 1; }

  dir="${1:-.}"
  dir="${dir%/}"
  dest="$dir/$f"

  cp -i "$source/$f" "$dest" || return 1
  printf '%s' "$dest" | pbcopy
  echo "$dest copied; path on clipboard."
}

lsa() {
 local dir="${1:-.}"
 local limit="${2:-20}"
 command ls -alth -- "$dir" | head -n $limit
}

reduce_image() {
  local filename=$1
  convert $filename -auto-orient -resize "${2:-50}"% -strip "${filename%.*}-sm.${filename##*.}"
}

set_work_passwd() {
  local user_id=$1
  dkrunner "User.find($user_id).update(password: ENV['BROWSER_CHECK_PASSWORD'])"
}

gh-del-branch() {
  gh api --method DELETE "repos/{owner}/{repo}/git/refs/heads/$1"
}

dkparallel() {
  dkrake "parallel:create[${1:-2}]" && dkrake "parallel:spec[${1:-2}]"
}

ethernet_ip() {
  ip -4 -o addr show | grep -E '^[0-9]+: (eth[^ ]*|en[^ ]*) ' | awk '{print $4}' | cut -d/ -f1
}

mlogin() {
  sudo machinectl shell "$1@"
}

http-mount() {
  local url="http://localhost:8765/$(basename "$1")"
  printf '\033]52;c;%s\a' "$(printf '%s' "$url" | base64 | tr -d '\n')"
  echo "$url"
  mise exec -- ruby -run -e httpd "$(dirname "$1")" -p 8765
}

dkgitui() {
  if ! docker image inspect gitui:master >/dev/null 2>&1; then
    docker build -t gitui:master "$HOME/oss/gitui" || return 1
  fi

  local ssh_args=()
  if [[ -n "$SSH_AUTH_SOCK" ]]; then
    ssh_args=(-v "$SSH_AUTH_SOCK:/ssh-agent" -e SSH_AUTH_SOCK=/ssh-agent)
  fi

  docker run --rm -it \
    -v "$(pwd):/repo" \
    -v "$HOME/.ssh:/root/.ssh:ro" \
    -v "$HOME/.gitconfig:/root/.gitconfig:ro" \
    "${ssh_args[@]}" \
    gitui:master "$@"
}

obsd() {
  local dir
  dir=$(fd --type d . ~/Documents/minimul | fzf) && printf '%s' "$dir" | pbcopy
}

obsf() {
  local match file sq="'"
  local preview_cmd='
    file="$1"; q="$2"
    out=$(CLICOLOR_FORCE=1 glow -s dark -w "${FZF_PREVIEW_COLUMNS:-80}" "$file")
    if [[ -n "$q" ]]; then
      args=()
      for w in $q; do args+=(-e "$w"); done
      printf "%s\n" "$out" | rg --passthru -i -F --color=always \
        --colors "match:bg:yellow" --colors "match:fg:black" --colors "match:style:bold" \
        "${args[@]}"
    else
      printf "%s\n" "$out"
    fi
  '

  match=$(
    rg --line-number --no-heading --color=always "" ~/Documents/minimul -g '*.md' \
      | OBSF_PREVIEW="$preview_cmd" fzf --ansi --delimiter : \
          --bind 'ctrl-d:preview-half-page-down,ctrl-u:preview-half-page-up' \
          --preview 'bash -c "$OBSF_PREVIEW" _ {1} {q}' \
          --preview-window 'up,60%,border-bottom'
  ) || return

  file="${match%%:*}"
  if [[ "$file" == *" "* || "$file" == *"$sq"* ]]; then
    printf "%s%s%s" "$sq" "${file//$sq/$sq\\$sq$sq}" "$sq" | pbcopy
  else
    printf '%s' "$file" | pbcopy
  fi
}
# WHEN MAKING CHANGES DO NOT FORGET TO SOURCE THIS FILE OR ~/.bash_profile BEFORE RUNNING
