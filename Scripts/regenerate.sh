#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
xcodegen generate
pod install
export GEM_HOME="$(grep -o 'GEM_HOME="[^"]*"' "$(command -v pod)" | head -1 | cut -d'"' -f2)"
ruby Scripts/integrate_pods.rb
