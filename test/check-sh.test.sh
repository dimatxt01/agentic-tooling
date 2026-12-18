#!/usr/bin/env bash
# scripts/check.sh generation: the right commands per stack, a TODO when nothing is found, valid bash, and a
# generated script that runs, lists failures and exits non-zero on failure.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok() { if [ "$1" = 0 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $2"; fi; }
gen() { node "$ROOT/bin/lib-check-sh.mjs" "$1" "$ROOT/templates/check.sh"; }
repo() { rm -rf "$T/r"; mkdir -p "$T/r"; for f in "$@"; do mkdir -p "$T/r/$(dirname "$f")"; : > "$T/r/$f"; done; }
pkg() { printf '%s' "$1" > "$T/r/package.json"; }
expect() { # name, then lines the generated script must contain
  local name="$1"; shift; local out; out="$(gen "$T/r")"
  printf '%s' "$out" | bash -n; ok $? "$name: generated script is not valid bash"
  for l in "$@"; do [[ "$out" == *"$l"* ]]; ok $? "$name: missing '$l'"; done
}
absent() { [[ "$(gen "$T/r")" != *"$1"* ]]; ok $? "$2"; }

repo package-lock.json tsconfig.json; pkg '{"scripts":{"lint":"eslint .","test":"vitest run"}}'
expect npm "[ -d node_modules ] || run install npm ci" "run typecheck npx tsc --noEmit" "run lint npm run lint" "run unit-tests npm test"
repo pnpm-lock.yaml; pkg '{"scripts":{"typecheck":"tsc","lint":"x","test:unit":"x","test":"x"}}'
expect pnpm "run install pnpm install --frozen-lockfile" "run typecheck pnpm run typecheck" "run unit-tests pnpm run test:unit"
repo yarn.lock .yarnrc.yml; pkg '{"scripts":{"lint":"x"}}'
expect yarn "yarn install --immutable" "run lint yarn run lint" 'todo "unit test command'
repo bun.lock; pkg '{"scripts":{"test":"echo \"Error: no test specified\" && exit 1"}}'
expect bun "bun install --frozen-lockfile" 'todo "unit test command' 'todo "lint command'
repo package-lock.json ios/App.xcworkspace/x android/gradlew; pkg '{"dependencies":{"expo":"1","react-native":"1"},"scripts":{"lint":"expo lint"}}'
expect expo "Expo / React Native" "run lint npm run lint"
absent xcodebuild "expo: native iOS build should stay in CI"; absent gradlew "expo: native Android build should stay in CI"
repo Package.swift
expect swiftpm "run build swift build" "run unit-tests swift test"
repo App.xcodeproj/project.pbxproj
expect xcode 'SCHEME=""' "-project App.xcodeproj" 'todo "set SCHEME'
repo gradlew settings.gradle.kts app/build.gradle.kts; printf 'plugins {\n  id("com.android.application")\n}\n' > "$T/r/app/build.gradle.kts"
expect android "run unit-tests ./gradlew --quiet test" "run lint ./gradlew --quiet lint"
repo gradlew settings.gradle.kts build.gradle.kts; printf 'plugins {\n  id("org.springframework.boot") version "3.4.0"\n  kotlin("jvm")\n}\n' > "$T/r/build.gradle.kts"
expect spring-kotlin "run check ./gradlew --quiet check"
absent "--quiet lint" "spring/kotlin: Android lint does not exist outside Android builds"
repo package-lock.json; pkg '{"dependencies":{"expo":"1"},"scripts":{"test":"jest --watchAll"}}'
expect expo-watch "run unit-tests npm test -- --watchAll=false"
repo pnpm-lock.yaml; pkg '{"scripts":{"test":"vitest --watch"}}'
expect vitest-watch "run unit-tests pnpm run test -- --watch=false"
repo package-lock.json; pkg '{"scripts":{"test":"jest --watchAll=false"}}'
expect jest-no-watch "run unit-tests npm test"
absent "--watchAll=false -- " "a script that already turns watching off should not get a second flag"
repo pyproject.toml uv.lock tests/test_x.py; printf '[tool.ruff]\n[tool.mypy]\n' > "$T/r/pyproject.toml"
expect python-uv "run install uv sync" "run typecheck uv run mypy ." "run lint uv run ruff check ." "run unit-tests uv run pytest -q"
repo requirements.txt; printf 'pytest\n' > "$T/r/requirements.txt"
expect python-pip "python3 -m venv .venv" "-r requirements.txt" "run unit-tests .venv/bin/python -m pytest -q" 'todo "Python lint'
repo go.mod .golangci.yml
expect go "run typecheck go vet ./..." "run lint golangci-lint run" "run unit-tests go test ./..."
repo Cargo.toml
expect rust "cargo check --all-targets" "cargo clippy --all-targets --quiet -- -D warnings" "cargo test --quiet"
repo go.mod package-lock.json; pkg '{"scripts":{"test":"x"}}'
expect go+node "# Node (npm)" "# Go"
repo README.md
expect none 'todo "add the typecheck, lint and unit test commands'

# run a generated script: failures listed, non-zero exit; then all green
repo package-lock.json node_modules/.keep; pkg '{"scripts":{"typecheck":"true","lint":"true","test":"exit 3"}}'
gen "$T/r" > "$T/r/check.sh"; mkdir -p "$T/r/scripts"; mv "$T/r/check.sh" "$T/r/scripts/check.sh"
unset GITHUB_ACTIONS   # these runs check local behaviour; the CI cases set it explicitly
out="$(bash "$T/r/scripts/check.sh" 2>&1)"; rc=$?
[ "$rc" != 0 ]; ok $? "failing tests did not make check.sh exit non-zero"
[[ "$out" == *"Failed: unit-tests"* ]]; ok $? "failures not listed: $out"
[[ "$out" != *"run install"* && "$out" != *"▶ install"* ]]; ok $? "installed although node_modules exists"
pkg '{"scripts":{"typecheck":"true","lint":"true","test":"true"}}'
out="$(bash "$T/r/scripts/check.sh" 2>&1)"; ok $? "check.sh failed although every check passes: $out"
[[ "$out" == *"All checks passed"* ]]; ok $? "no pass summary"
repo README.md; mkdir -p "$T/r/scripts"; gen "$T/r" > "$T/r/scripts/check.sh"
out="$(bash "$T/r/scripts/check.sh" 2>&1)"; ok $? "the TODO fallback should not fail"
[[ "$out" == *"TODO (fill in scripts/check.sh)"* ]]; ok $? "TODO fallback not reported"
out="$(GITHUB_ACTIONS=true bash "$T/r/scripts/check.sh" 2>&1)"; [ $? != 0 ]; ok $? "in CI, a check.sh that ran nothing should fail"
[[ "$out" == *"fill in scripts/check.sh"* ]]; ok $? "CI failure should say to fill in scripts/check.sh"
# partial TODOs stay warnings in CI as long as some check ran
repo package-lock.json node_modules/.keep; pkg '{"scripts":{"test":"true"}}'; mkdir -p "$T/r/scripts"; gen "$T/r" > "$T/r/scripts/check.sh"
out="$(GITHUB_ACTIONS=true bash "$T/r/scripts/check.sh" 2>&1)"; ok $? "in CI, partial TODOs should not fail: $out"
[[ "$out" == *"TODO (fill in scripts/check.sh): lint command"* ]]; ok $? "partial TODO not reported"
echo "$pass passed, $fail failed"; [ "$fail" = 0 ]
