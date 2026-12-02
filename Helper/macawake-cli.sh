#!/bin/bash
# macawake: control MacAwake from the command line. Installed inside the app as
# MacAwake.app/Contents/Resources/macawake. Link it onto your PATH with:
#   sudo ln -sf /Applications/MacAwake.app/Contents/Resources/macawake /usr/local/bin/macawake
#
# Every command becomes a macawake:// URL sent with `open -g` (MacAwake stays in the background and
# is launched if it isn't running). Arguments are checked here first; the app checks them again.
set -uo pipefail

prog="macawake"
max_minutes=1440
default_hold=60

usage() {
    cat <<EOF
Usage:
  $prog start <minutes>           Keep awake for 1–$max_minutes minutes, then Off
  $prog start --until HH:MM       Keep awake until a time (24-hour; a time already passed means tomorrow)
  $prog extend <minutes>          Add time to the running timer (starts one if none is running)
  $prog stop                      Stop the timer (then Off)
  $prog always | calendar | off   Switch mode
  $prog run [--] <command> [args] Run a command and keep awake until it exits, whatever the mode
  $prog hold [minutes]            Keep awake while the program that ran this (a terminal, an AI agent)
                                  is open, for at most <minutes> (default $default_hold, max $max_minutes),
                                  whatever the mode. Run it again to extend.
  $prog release                   End that hold
  $prog install-skill [agent]     Teach AI agents these commands. agent: claude (Claude Code),
                                  codex (Codex and others that read ~/.agents/skills) or all (default)
  $prog status                    Show the current mode and timer
  $prog help
EOF
}

die() { echo "$prog: $1" >&2; exit 2; }

# Prints the number if $1 is 1–4 digits within 1…max_minutes, else fails.
check_minutes() {
    [[ "${1:-}" =~ ^[0-9]{1,4}$ ]] || return 1
    local n=$((10#$1))
    (( n >= 1 && n <= max_minutes )) || return 1
    echo "$n"
}

# The program that ran this command: the nearest ancestor that isn't a shell. An agent's terminal
# commands run through a shell, so this is the agent itself. Prints its PID, or fails.
owner_pid() {
    local pid=$PPID comm i
    for i in 1 2 3 4 5 6; do
        [[ "$pid" =~ ^[0-9]{1,7}$ && "$pid" -gt 1 ]] || return 1
        comm=$(ps -o comm= -p "$pid" 2>/dev/null) || return 1
        comm=${comm##*/}
        comm=${comm#-}
        case "$comm" in
            sh|bash|zsh|dash|fish|env|login|sudo|nohup) pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ') ;;
            "") return 1 ;;
            *) echo "$pid"; return 0 ;;
        esac
    done
    return 1
}

send() {
    open -g "macawake://$1" 2>/dev/null || { echo "$prog: couldn't reach MacAwake. Is it installed?" >&2; exit 1; }
}

cmd="${1:-help}"
[[ $# -gt 0 ]] && shift

case "$cmd" in
    start)
        if [[ "${1:-}" == "--until" ]]; then
            [[ $# -eq 2 && "$2" =~ ^([01][0-9]|2[0-3]):[0-5][0-9]$ ]] || die "start --until needs a time like 18:30"
            send "start?until=$2"
        else
            [[ $# -eq 1 ]] || die "start needs minutes (1–$max_minutes) or --until HH:MM"
            n=$(check_minutes "$1") || die "minutes must be a whole number from 1 to $max_minutes"
            send "start?minutes=$n"
        fi
        ;;
    extend)
        [[ $# -eq 1 ]] || die "extend needs minutes (1–$max_minutes)"
        n=$(check_minutes "$1") || die "minutes must be a whole number from 1 to $max_minutes"
        send "extend?minutes=$n"
        ;;
    stop|always|calendar|off)
        [[ $# -eq 0 ]] || die "$cmd takes no arguments"
        send "$cmd"
        ;;
    run)
        [[ "${1:-}" == "--" ]] && shift
        [[ $# -gt 0 ]] || die "run needs a command, for example: $prog run -- claude"
        command -v "$1" >/dev/null 2>&1 || die "command not found: $1"
        # Hold this process, then exec the command in it: same PID, same terminal, same exit code.
        # MacAwake notices when it exits. Without MacAwake, fall back to caffeinate.
        if ! open -g "macawake://hold?pid=$$" 2>/dev/null; then
            echo "$prog: MacAwake not available, using caffeinate" >&2
            exec caffeinate -i "$@"
        fi
        exec "$@"
        ;;
    hold|release)
        if [[ "$cmd" == hold ]]; then
            [[ $# -le 1 ]] || die "hold takes at most one argument: minutes (1–$max_minutes)"
            n=$default_hold
            if [[ $# -eq 1 ]]; then n=$(check_minutes "$1") || die "minutes must be a whole number from 1 to $max_minutes"; fi
        else
            [[ $# -eq 0 ]] || die "release takes no arguments"
        fi
        pid=$(owner_pid) || die "couldn't find the program that ran this command"
        name=$(ps -o comm= -p "$pid" 2>/dev/null); name=${name##*/}
        if [[ "$cmd" == hold ]]; then
            send "hold?pid=$pid&minutes=$n"
            echo "MacAwake: keeping the Mac awake for up to $n min while $name (pid $pid) is open. Run '$prog release' when done."
        else
            send "release?pid=$pid"
            echo "MacAwake: released the hold for $name (pid $pid). Normal sleep applies again."
        fi
        ;;
    install-skill)
        [[ $# -le 1 ]] || die "install-skill takes at most one argument: claude, codex or all"
        case "${1:-all}" in
            claude) targets=("$HOME/.claude/skills") ;;
            codex)  targets=("$HOME/.agents/skills") ;;
            all)    targets=("$HOME/.claude/skills" "$HOME/.agents/skills") ;;
            *) die "install-skill: choose claude, codex or all" ;;
        esac
        src="$(cd "$(dirname "$(readlink -f "$0" 2>/dev/null || echo "$0")")" && pwd)/SKILL.md"
        [[ -f "$src" ]] || { echo "$prog: SKILL.md not found next to this command ($src)" >&2; exit 1; }
        for dir in "${targets[@]}"; do
            dest="$dir/macawake"
            mkdir -p "$dest" && cp "$src" "$dest/SKILL.md" || { echo "$prog: couldn't write $dest/SKILL.md" >&2; exit 1; }
            echo "Installed $dest/SKILL.md"
        done
        echo "New agent sessions will know how to keep your Mac awake. Run this again after updating MacAwake."
        ;;
    status)
        [[ $# -eq 0 ]] || die "status takes no arguments"
        mode=$(defaults read local.macawake.app mode 2>/dev/null || echo auto)
        case "$mode" in
            auto) echo "Mode: calendar" ;;
            alwaysOn) echo "Mode: always" ;;
            timed)
                until=$(defaults read local.macawake.app timedUntil 2>/dev/null || echo 0)
                until=${until%%.*}
                if [[ "$until" =~ ^[0-9]+$ && "$until" -gt 0 ]]; then
                    echo "Mode: timer, until $(date -r "$until" '+%H:%M')"
                else
                    echo "Mode: timer"
                fi
                ;;
            *) echo "Mode: $mode" ;;
        esac
        pgrep -xq MacAwake || echo "MacAwake isn't running."
        echo "(Holds from '$prog run' and '$prog hold' aren't shown here; see the panel.)"
        ;;
    help|-h|--help)
        usage
        ;;
    *)
        usage >&2
        exit 2
        ;;
esac
