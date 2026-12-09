#!/usr/bin/env bash
# All free checks (also what CI runs).
set -e
cd "$(dirname "$0")"
bash test/config.test.sh
bash test/guard.test.sh
bash test/critical-paths.test.sh
bash test/init.test.sh
