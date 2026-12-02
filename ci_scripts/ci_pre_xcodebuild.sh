#!/bin/bash
set -euo pipefail

if [[ "${CI_XCODEBUILD_ACTION:-}" != archive ]]; then
    exit 0
fi

cd "${CI_PRIMARY_REPOSITORY_PATH:?Xcode Cloud checkout path is required}"

url="${SUPABASE_URL:-}"
key="${SUPABASE_PUBLISHABLE_KEY:-}"
if [[ ! "$url" =~ ^https://[A-Za-z0-9.:-]+/?$ ]]; then
    printf 'error: Set SUPABASE_URL to the HTTPS project URL in the Xcode Cloud workflow.\n' >&2
    exit 1
fi
if [[ ! "$key" =~ ^[A-Za-z0-9_.-]+$ ]]; then
    printf 'error: Set SUPABASE_PUBLISHABLE_KEY in the Xcode Cloud workflow.\n' >&2
    exit 1
fi

CONFIGURATION=Release SUPABASE_AUTH_CALLBACK_URL=matlogg://auth/callback \
    python3 scripts/validate-release-configuration.py

# Break up the protocol separator so xcconfig does not parse it as a comment.
umask 077
printf 'SUPABASE_URL = https:/$()/%s\nSUPABASE_PUBLISHABLE_KEY = %s\n' \
    "${url#https://}" "$key" > Config/Supabase-Release.xcconfig.local
