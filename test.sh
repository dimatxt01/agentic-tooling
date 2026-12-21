#!/usr/bin/env bash
# All free checks (also what CI runs).
set -e
cd "$(dirname "$0")"
bash test/config.test.sh
bash test/guard.test.sh
bash test/critical-paths.test.sh
bash test/init.test.sh
bash test/settings.test.sh
bash test/personal-settings.test.sh
bash test/codeowners.test.sh
bash test/protect.test.sh
bash test/check-sh.test.sh
bash test/on-stop.test.sh
bash test/update.test.sh
bash test/stop-dedupe.test.sh
