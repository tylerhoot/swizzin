#!/bin/bash
# Offline checks for the release table and apt component editor.
# Does not need root, apt, or a Debian 13 machine.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
# shellcheck disable=SC1091
source "${root}/sources/functions/os"

fail() {
    printf 'FAIL: %s\n' "$1" >&2
    exit 1
}

_os_is_supported debian trixie || fail "debian trixie should be supported"
_os_is_supported debian bookworm || fail "debian bookworm should be supported"
_os_is_supported ubuntu noble || fail "ubuntu noble should be supported"
_os_is_supported ubuntu resolute || fail "ubuntu resolute should be supported"
if _os_is_supported debian buster; then
    fail "debian buster should not be supported"
fi
if _os_is_supported raspbian bookworm; then
    fail "raspbian should not be supported"
fi

pretty="$(_os_supported_pretty)"
[[ "$pretty" == *"13 (trixie)"* ]] || fail "pretty list missing trixie: $pretty"
[[ "$pretty" == *"26.04 (resolute)"* ]] || fail "pretty list missing resolute: $pretty"

# The component editor is in apt, which logs through color helpers. Stub those.
log="$(mktemp)"
export log
echo_info() { :; }
echo_warn() { :; }
echo_log_only() { :; }
echo_error() { :; }
export -f echo_info echo_warn echo_log_only echo_error
# shellcheck disable=SC1091
source "${root}/sources/functions/apt"

tmp="$(mktemp --suffix=.sources)"
cat > "$tmp" << 'EOF'
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie trixie-updates
Components: main non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg

Types: deb
URIs: http://security.debian.org/debian-security
Suites: trixie-security
Components: main
EOF

_apt_file_add_components "$tmp" contrib non-free non-free-firmware

grep -q 'Components: main non-free-firmware contrib non-free$' "$tmp" || fail "deb822 main archive did not gain contrib and non-free as whole words"
# security stanza had only main, so all three components are new
grep -q 'Components: main contrib non-free non-free-firmware$' "$tmp" || fail "deb822 security stanza was not updated"

# running it again must not append duplicates
_apt_file_add_components "$tmp" contrib non-free non-free-firmware && fail "second run should report no change"
grep -c 'non-free-firmware contrib non-free$' "$tmp" | grep -qx 1 || fail "components were duplicated"

classic="$(mktemp --suffix=.list)"
cat > "$classic" << 'EOF'
deb http://deb.debian.org/debian trixie main non-free-firmware
deb http://security.debian.org/debian-security trixie-security main
deb [signed-by=/usr/share/keyrings/nodesource.gpg] https://deb.nodesource.com/node_20.x nodistro main
EOF
_apt_file_add_components "$classic" contrib non-free
grep -q '^deb http://deb.debian.org/debian trixie main non-free-firmware contrib non-free$' "$classic" || fail "one-line debian archive was not updated"
grep -q 'nodistro main$' "$classic" || fail "third-party source was modified"

rm -f "$tmp" "$classic" "$log"
printf 'supported-os: ok\n'
