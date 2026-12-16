#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

export PATH="${HOME}/.moon/bin:${PATH}"

pkgs=(ChartsCore ChartsUi)

echo "==> 1. moon fmt --check"
moon fmt --check "${pkgs[@]}"

echo "==> 2. moon check --deny-warn (native + js)"
moon check --deny-warn --target native "${pkgs[@]}"
moon check --deny-warn --target js "${pkgs[@]}"

echo "==> 3. moon test (native + js)"
moon test --target native "${pkgs[@]}"
moon test --target js "${pkgs[@]}"

echo "charts ci: PASS"
