#!/usr/bin/env bash
# agentic install --personal-settings: shows a diff, writes only on "y", keeps the user's settings,
# keeps "$defaults" in every autoMode list, and never sets bypassPermissions. Uses a temp dir, never ~/.claude.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
D="$(mktemp -d)"; trap 'rm -rf "$D"' EXIT
export AGENTIC_CLAUDE_DIR="$D"; S="$D/settings.json"
pass=0; fail=0
ok() { if [ "$1" = 0 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $2"; fi; }
q() { node -e "const s=require(process.argv[1]);process.exit(($1)?0:1)" "$S"; }
printf '{"permissions":{"defaultMode":"bypassPermissions","deny":["Read(~/.netrc)"]},"autoMode":{"allow":["Staging deploys are fine"]},"theme":"dark"}\n' > "$S"
cp "$S" "$D/orig.json"

out="$(echo n | "$ROOT/bin/agentic" install --personal-settings)"
cmp -s "$S" "$D/orig.json"; ok $? "answer n changed the file"
[[ "$out" == *'+    "defaultMode": "auto"'* ]]; ok $? "no diff shown before asking"
out="$("$ROOT/bin/agentic" install --personal-settings < /dev/null)"
cmp -s "$S" "$D/orig.json"; ok $? "no answer changed the file"

echo y | AGENTIC_GITHUB_ORGS=acme,beta "$ROOT/bin/agentic" install --personal-settings --sandbox >/dev/null
q 's.permissions.defaultMode==="auto"'; ok $? "defaultMode is not auto"
q 'Object.values(s.autoMode).every(l=>l[0]==="$defaults")'; ok $? "an autoMode list lost \$defaults"
q 's.autoMode.allow.includes("Staging deploys are fine")'; ok $? "user autoMode rule dropped"
q 's.autoMode.environment.some(x=>x.includes("acme"))&&s.autoMode.environment.some(x=>x.includes("beta"))&&!s.autoMode.environment.some(x=>x.includes("<your-github-org>"))'; ok $? "orgs not filled in"
q '["Read(~/.ssh/**)","Read(~/.aws/**)","Read(~/.netrc)"].every(r=>s.permissions.deny.includes(r))'; ok $? "deny rules missing or user rule dropped"
q 's.theme==="dark"'; ok $? "unrelated key dropped"
q 's.sandbox&&s.sandbox.enabled===true&&s.sandbox.allowUnsandboxedCommands===false'; ok $? "--sandbox not applied"
ls "$D"/settings.json.bak.* >/dev/null 2>&1; ok $? "no backup written"
grep -rq bypassPermissions "$ROOT/templates"; [ $? = 1 ]; ok $? "a template sets bypassPermissions"
out="$(echo y | "$ROOT/bin/agentic" install --personal-settings --sandbox)"
[[ "$out" == *"no changes"* ]]; ok $? "second run is not a no-op"
echo "$pass passed, $fail failed"; [ "$fail" = 0 ]
