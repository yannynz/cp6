#!/usr/bin/env bash
set -euo pipefail

echo "Running flutter analyze..."
flutter analyze

echo "Running flutter test..."
flutter test
