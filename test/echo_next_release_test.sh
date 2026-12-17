#!/usr/bin/env bash
set -Eeu

# Tests bin/echo_next_release.sh, which reads commit subjects on stdin and
# prints the release after the highest [RELEASE=x.y.z] among them.
#
# Use: test/echo_next_release_test.sh

readonly ROOT_DIR="$(cd "$(dirname "${0}")/.." && pwd)"
readonly SCRIPT="${ROOT_DIR}/bin/echo_next_release.sh"
# Assigned before readonly, so a failed mktemp stops the test under set -e.
SCRATCH="$(mktemp -d)"
readonly SCRATCH
trap 'rm -rf "${SCRATCH}"' EXIT

failures=0

check()
{
  # Runs the script on the given subjects and compares its exit status,
  # stdout and stderr with the expected ones, reporting any difference.
  local -r name="${1}" subjects="${2}"
  local -r expected_status="${3}" expected_stdout="${4}" expected_stderr="${5}"
  local status=0
  printf '%s' "${subjects}" | "${SCRIPT}" > "${SCRATCH}/stdout" 2> "${SCRATCH}/stderr" || status=$?
  local -r stdout="$(cat "${SCRATCH}/stdout")"
  local -r stderr="$(cat "${SCRATCH}/stderr")"
  if [ "${status}" != "${expected_status}" ] || [ "${stdout}" != "${expected_stdout}" ] || [ "${stderr}" != "${expected_stderr}" ]; then
    echo "FAIL ${name}"
    echo "  status: expected '${expected_status}' got '${status}'"
    echo "  stdout: expected '${expected_stdout}' got '${stdout}'"
    echo "  stderr: expected '${expected_stderr}' got '${stderr}'"
    failures=$((failures + 1))
  fi
}

check 'the patch after the newest release' \
"$(printf '%s\n' \
  'Merge pull request #6 from cyber-dojo/drop-amd64-pins' \
  '[RELEASE=0.1.504] add red/amber/green scheme' \
  '[RELEASE=0.1.503] add avatar-fork functionality to saver')" \
  0 '0.1.505' ''

check 'the highest release by number, not by position or as text' \
"$(printf '%s\n' \
  '[RELEASE=0.1.99] multi-arch services' \
  '[RELEASE=0.1.504] add red/amber/green scheme' \
  '[RELEASE=0.1.503] add avatar-fork functionality to saver')" \
  0 '0.1.505' ''

check 'only a subject that starts with the release counts' \
"$(printf '%s\n' \
  'Revert "[RELEASE=0.1.600] try a new scheme"' \
  '[RELEASE=0.1.504] add red/amber/green scheme')" \
  0 '0.1.505' ''

check 'no release among the subjects is an error' \
"$(printf '%s\n' \
  'Merge pull request #6 from cyber-dojo/drop-amd64-pins' \
  'Drop the copy of prod images to Docker Hub')" \
  1 '' 'No subject starts with [RELEASE=x.y.z], so there is no release to follow.'

if [ "${failures}" != 0 ]; then
  echo "${failures} failed"
  exit 1
fi
echo 'All passed'
