#!/usr/bin/env bash
# Checks that code breaking the contract is refused by the compiler, with the expected error.
# Blood has no built-in test for this, so each snippet is checked as a throwaway package that
# depends on a copy of this one.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

try() { # NAME EXPECTED_ERROR (or "ok") CODE
    local dir="$work/$1" out status=0
    mkdir -p "$dir/quest" "$dir/user"
    cp "$here/quest.blood" "$dir/quest/"
    echo 'Workspace { members: ["quest", "user"] }' > "$dir/workspace.blood"
    echo 'Package { name: "quest" }' > "$dir/quest/package.blood"
    echo 'Package { name: "user", deps: [Dep { name: "quest" }] }' > "$dir/user/package.blood"
    printf 'namespace user\n%s\n' "$3" > "$dir/user/user.blood"
    out=$(cd "$dir" && blood --no-color check 2>&1) || status=$?
    if [[ $2 == ok && $status == 0 ]] || [[ $2 != ok && $status != 0 && $out == *"rejected $2:"* && $out == *"1 definition(s) refused"* ]]; then
        echo "pass $1"
    else
        printf 'FAIL %s: wanted %s, exit status %s\n%s\n' "$1" "$2" "$status" "$out"
        return 1
    fi
}

pids=()
try control-valid-use ok \
    'pub fn f(mut q: quest.Quest) fails { quest.Rejected } { q.set_state(.Mentioned)? }' & pids+=($!)
try R1-R2-build-without-new privacy_violation \
    'pub fn f() -> quest.Quest { quest.Quest { name: "", standing: .Completed } }' & pids+=($!)
try R5-write-state-directly sealed_field_write \
    'pub fn f(mut q: quest.Quest) { q.standing = .Completed }' & pids+=($!)
try R6-set-botched unknown_field \
    'pub fn f(mut q: quest.Quest) fails { quest.Rejected } { q.set_state(.Botched)? }' & pids+=($!)
try R14-ignore-rejection unhandled_failure \
    'pub fn f(mut q: quest.Quest) { q.botch() }' & pids+=($!)

failed=0
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
exit "$failed"
