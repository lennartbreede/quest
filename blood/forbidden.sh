#!/usr/bin/env bash
# Checks that the compiler refuses code that breaks the contract. Each snippet is
# added to a temporary copy of the package, in a namespace of its own.
set -euo pipefail
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp package.blood quest.blood "$work"

expect() { # NAME, EXPECTED OUTPUT, CODE
    printf 'namespace quest.snippet\n%s\n' "$3" > "$work/snippet.blood"
    output=$(cd "$work" && blood --no-color check 2>&1) || true
    if [[ $output != *"$2"* ]]; then
        printf 'FAIL %s\n%s\n' "$1" "$output"
        exit 1
    fi
    echo "pass $1"
}

expect "control: valid code compiles" "ok: check" \
    'pub fn f(mut q: quest.Quest) fails { quest.Rejected } { q.set_state(.Mentioned)? }'
expect "R1 R2: building a quest without new" "rejected privacy_violation" \
    'pub fn f() -> quest.Quest { quest.Quest { name: "", state: .Normal(.Completed) } }'
expect "R5: writing the state directly" "rejected sealed_field_write" \
    'pub fn f(mut q: quest.Quest) { q.state = .Normal(.Completed) }'
expect "R6: setting Botched" "rejected unknown_field" \
    'pub fn f(mut q: quest.Quest) fails { quest.Rejected } { q.set_state(.Botched)? }'
expect "R14: ignoring a rejection" "rejected unhandled_failure" \
    'pub fn f(mut q: quest.Quest) { q.botch() }'
