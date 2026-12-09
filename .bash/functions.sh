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

function time-tables {
  # ig20180122 - displays meeting options in other time zones
  # ml20220712 - Linux GNU date compatible
  # set the following variable to the start and end of your working day
  myday="0 23" # start and end time, with one space
  # set the local TZ
  myplace='America/New_York'
  # set the most common places
  place[1]='UTC'
  place[2]='Europe/Athens'
  place[3]='America/Chicago' # Houston as well
  place[4]='Europe/Amsterdam'
  place[5]='America/Denver'
  place[6]='America/Los_Angeles'
  place[7]='Australia/Brisbane'
  # add cities using place[5], etc.
  # set the date format for search
  dfmt="%m/%d" # date format for meeting date \
  # New format so It can be used as argument
  hfmt="+%B %e, %Y" # date format for the header
  # no need to change onwards
  format1="%-13s " # Increase if your cities are large
  format2="%02d "
  mdate=$1
  if [[ "$1" == "" ]]; then mdate=`date +"$dfmt"`; fi
  # date -j -f "$dfmt" "$hfmt" "$mdate"
  date -d $mdate "$hfmt" # GNU linux compliant
  here=`TZ=$myplace date -d $mdate +%z` # Same Here
  here=$((`printf "%g" $here` / 100))
  printf "$format1" "Eastern USA"
  printf "$format2" `seq $myday`
  printf "\n"
  for i in `seq 1 "${#place[*]}"`
  do
    there=`TZ=${place[$i]} date -d "$mdate" +%z` # same here
    there=$((`printf "%g" $there` / 100))
    city[$i]=${place[$i]/*\//}
    tdiff[$i]=$(($there - $here))
    printf "$format1" ${city[$i]}
    for j in `seq $myday`
    do
        printf "$format2" $(($j+${tdiff[$i]}))
    done
    printf "(%+d)\n" ${tdiff[$i]}
  done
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

rails_log_since() {
  if [ $# -lt 3 ]; then
    echo "usage: rails_log_since <project_dir> <duration> [log_name] <destination>" >&2
    echo "  e.g. rails_log_since ~/www/bldup-3000 '15 minutes' tmp/3000.log" >&2
    return 1
  fi
  local project_dir=${1%/}
  local duration=$2
  local destination=${!#}
  local log_name=development.log
  [ $# -ge 4 ] && log_name=$3
  local log_file=$project_dir/log/$log_name
  [ -f "$log_file" ] || { echo "rails_log_since: no log at $log_file" >&2; return 1; }
  local since
  since=$(date -d "$duration ago" '+%Y-%m-%d %H:%M:%S') || return 1

  awk -v since="$since" 'started || substr($0,1,19) >= since { started = 1; print }' "$log_file" \
    | sed 's/\x1b\[[0-9;]*m//g' > "$destination"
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
# WHEN MAKING CHANGES DO NOT FORGET TO SOURCE THIS FILE OR ~/.bash_profile BEFORE RUNNING
