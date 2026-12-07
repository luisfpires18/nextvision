#!/usr/bin/env bash
# Project checks. The ai-workflow runner runs this on the PR branch before merge.
# Fast, deterministic, non-interactive; no full build.
# Subset of `npm run verify` (CI): data/access/admin/legal validators, icons
# check and `astro check` (typecheck). Skips `astro build` and the validators
# that read dist/ (routes, seo, analytics, pwa, media); CI covers those.
set -euo pipefail
npm ci --no-audit --no-fund
npm run validate:data
npm run test:access
npm run test:admin
npm run validate:legal
npm run icons:check
npm run check
