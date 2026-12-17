#!/usr/bin/env bash
set -Eeu

show_help()
{
  cat <<'EOF'
Usage: git log --format=%s origin/main | bin/echo_next_release.sh

Reads commit subjects on stdin and prints the release after the highest
[RELEASE=x.y.z] that starts a subject, by bumping its patch number.
Exits 1, printing nothing on stdout, when no subject starts with one.

Options:
  -h    Show this help

Example:
  printf '%s\n' '[RELEASE=0.1.504] add red/amber/green scheme' | bin/echo_next_release.sh
  # prints 0.1.505
EOF
}

if [ "${1:-}" = '-h' ]; then
  show_help
  exit 0
fi

highest="$(sed -n -E 's/^\[RELEASE=([0-9]+\.[0-9]+\.[0-9]+)\].*/\1/p' \
  | sort -t. -k1,1n -k2,2n -k3,3n \
  | tail -n 1)"

if [ -z "${highest}" ]; then
  echo 'No subject starts with [RELEASE=x.y.z], so there is no release to follow.' >&2
  exit 1
fi

IFS=. read -r major minor patch <<< "${highest}"
echo "${major}.${minor}.$((patch + 1))"
