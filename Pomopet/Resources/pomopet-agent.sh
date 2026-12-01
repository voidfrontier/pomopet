#!/bin/bash
# pomopet-agent — beri tahu naga Pomopet status agent coding (Claude Code, Antigravity, script sendiri).
#
#   pomopet-agent <working|waiting|idle|done|error> [--name NAMA] [--id ID] [--message TEKS]
#   pomopet-agent react <happy|petted|sneeze|nudge|sad> [--message TEKS]
#   pomopet-agent <state> --claude    # baca JSON hook Claude Code dari stdin (session_id, cwd, message)
#
# Selalu keluar dengan kode 0 supaya tidak pernah mengganggu agent.
set -u

command="${1:-}"
[ $# -gt 0 ] && shift
mood=""
if [ "$command" = "react" ]; then
  mood="${1:-happy}"
  [ $# -gt 0 ] && shift
fi

name=""; id=""; message=""; claude=0
while [ $# -gt 0 ]; do
  case "$1" in
    --name) name="${2:-}"; shift 2 || shift ;;
    --id) id="${2:-}"; shift 2 || shift ;;
    --message) message="${2:-}"; shift 2 || shift ;;
    --claude) claude=1; shift ;;
    *) shift ;;
  esac
done

if [ "$claude" = 1 ]; then
  input="$(cat)"
  field() {
    printf '%s' "$input" | perl -MJSON::PP -0777 -e '
      binmode STDOUT, ":utf8";
      my $j = eval { decode_json(join("", <STDIN>)) } || {};
      my $v = $j->{$ARGV[0]};
      print defined $v && !ref $v ? $v : "";
    ' "$1" 2>/dev/null
  }
  [ -z "$id" ] && id="$(field session_id)"
  cwd="$(field cwd)"
  [ -z "$name" ] && name="claude · ${cwd##*/}"
  [ -z "$message" ] && message="$(field message)"
fi

enc() { printf '%s' "$1" | perl -pe 's/([^A-Za-z0-9._~-])/sprintf("%%%02X", ord($1))/seg'; }

if [ "$command" = "react" ]; then
  url="pomopet://react?mood=$(enc "$mood")&message=$(enc "$message")"
else
  url="pomopet://agent?state=$(enc "$command")&id=$(enc "$id")&name=$(enc "$name")&message=$(enc "$message")"
fi

open -g "$url" >/dev/null 2>&1 || true
exit 0
