#!/usr/bin/env bash
# agentic protect: prints branch protection and calls gh only with --apply. gh is a stub that records its calls.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
D="$(mktemp -d)"; trap 'rm -rf "$D"' EXIT
mkdir -p "$D/bin"; printf '#!/usr/bin/env bash\necho "$*" >> "%s/gh.calls"; cat > "%s/gh.stdin"\n' "$D" "$D" > "$D/bin/gh"; chmod +x "$D/bin/gh"
export PATH="$D/bin:$PATH"
pass=0; fail=0
ok() { if [ "$1" = 0 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $2"; fi; }
body() { sed -n '/^{/,/^}/p'; }
j() { node -e "let s='';process.stdin.on('data',d=>s+=d).on('end',()=>{const b=JSON.parse(s);process.exit(($1)?0:1)})"; }

out="$("$ROOT/bin/agentic" protect acme/web)"
[ ! -e "$D/gh.calls" ]; ok $? "print mode called gh"
[[ "$out" == *"repos/acme/web/branches/main/protection"* ]]; ok $? "wrong endpoint: $out"
[[ "$out" == *"replaces the branch's whole existing protection"* ]]; ok $? "no warning that the PUT replaces existing protection"
printf '%s\n' "$out" | body | j 'b.required_status_checks.strict&&b.required_status_checks.checks[0].context==="check"&&b.required_status_checks.checks[0].app_id===15368'; ok $? "required check not pinned to Actions"
printf '%s\n' "$out" | body | j 'b.enforce_admins===true&&b.required_pull_request_reviews.require_code_owner_reviews===true&&b.required_conversation_resolution===true'; ok $? "admins, code owners or conversations not required"
printf '%s\n' "$("$ROOT/bin/agentic" protect acme/web --solo --check ci/check)" | body | j 'b.required_pull_request_reviews.required_approving_review_count===0&&b.required_status_checks.checks[0].context==="ci/check"'; ok $? "--solo or --check ignored"

# a local path: owner/name from origin, branch from origin/HEAD
R="$D/repo"; git init -q "$R"; git -C "$R" remote add origin git@github.com:acme/api.git
git -C "$R" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/trunk
[[ "$("$ROOT/bin/agentic" protect "$R")" == *"repos/acme/api/branches/trunk/protection"* ]]; ok $? "path not resolved to acme/api@trunk"

"$ROOT/bin/agentic" protect acme/web --apply >/dev/null
grep -q 'api -X PUT repos/acme/web/branches/main/protection --input -' "$D/gh.calls"; ok $? "--apply did not call gh api"
j 'b.enforce_admins===true' < "$D/gh.stdin"; ok $? "--apply sent the wrong body"
"$ROOT/bin/agentic" protect 'bad slug' >/dev/null 2>&1; [ $? != 0 ]; ok $? "accepted an invalid repo"
echo "$pass passed, $fail failed"; [ "$fail" = 0 ]
