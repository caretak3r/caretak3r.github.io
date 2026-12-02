#!/usr/bin/env bash
set -euo pipefail

# Create a new Markdown post in content/posts/ with valid YAML front matter.
# Usage:
#   ./scripts/new-post.sh "<Title>" [--tags "tag1,tag2"] [--description "One-line summary"] [--draft] [--open]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
POSTS_DIR="$REPO_ROOT/content/posts"

usage() {
  cat <<'EOF'
Usage: ./scripts/new-post.sh "<Title>" [options]

Options:
  --tags "a,b"          Comma-separated tags (default: empty)
  --description "..."   One-line summary (default: empty)
  --draft               Create with draft: true (default: false)
  --open                Open the new file in $EDITOR (or vi)
  -h, --help            Show this help message
EOF
}

TITLE=""
TAGS=""
DESCRIPTION=""
DRAFT="false"
OPEN_EDITOR="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --tags)
      if [[ $# -lt 2 ]]; then
        echo "Error: --tags requires a value." >&2
        usage >&2
        exit 1
      fi
      TAGS="$2"
      shift 2
      ;;
    --description)
      if [[ $# -lt 2 ]]; then
        echo "Error: --description requires a value." >&2
        usage >&2
        exit 1
      fi
      DESCRIPTION="$2"
      shift 2
      ;;
    --draft)
      DRAFT="true"
      shift
      ;;
    --open)
      OPEN_EDITOR="true"
      shift
      ;;
    -*)
      echo "Error: unknown option '$1'." >&2
      usage >&2
      exit 1
      ;;
    *)
      if [[ -z "$TITLE" ]]; then
        TITLE="$1"
      else
        TITLE="$TITLE $1"
      fi
      shift
      ;;
  esac
done

if [[ -z "${TITLE// /}" ]]; then
  echo "Error: post title is required." >&2
  usage >&2
  exit 1
fi

slugify() {
  local input="$1"
  local slug
  slug="$(printf '%s' "$input" \
    | tr '[:upper:]' '[:lower:]' \
    | LC_ALL=C sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//; s/-+/-/g')"
  printf '%s' "$slug"
}

escape_yaml_str() {
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  printf '%s' "$s"
}

format_tags() {
  local raw="$1"
  if [[ -z "${raw// /}" ]]; then
    printf '[]'
    return
  fi
  local IFS=','
  local -a parts
  read -r -a parts <<< "$raw"
  local out="["
  local first=1
  local item trimmed escaped
  for item in "${parts[@]}"; do
    trimmed="$(printf '%s' "$item" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//')"
    if [[ -z "$trimmed" ]]; then
      continue
    fi
    escaped="$(escape_yaml_str "$trimmed")"
    if [[ $first -eq 1 ]]; then
      out+="\"$escaped\""
      first=0
    else
      out+=", \"$escaped\""
    fi
  done
  out+="]"
  printf '%s' "$out"
}

SLUG="$(slugify "$TITLE")"
if [[ -z "$SLUG" ]]; then
  echo "Error: could not derive a valid ASCII slug from title '$TITLE'." >&2
  exit 1
fi

DATE_PREFIX="$(date +%Y-%m-%d)"
TZ_RAW="$(date +%z)"
TZ_FMT="${TZ_RAW:0:3}:${TZ_RAW:3:2}"
TIMESTAMP="$(date +%Y-%m-%dT%H:%M:%S)${TZ_FMT}"

mkdir -p "$POSTS_DIR"
TARGET_FILE="$POSTS_DIR/${DATE_PREFIX}-${SLUG}.md"

if [[ -e "$TARGET_FILE" ]]; then
  echo "Error: target file already exists: $TARGET_FILE" >&2
  exit 1
fi

ESCAPED_TITLE="$(escape_yaml_str "$TITLE")"
ESCAPED_DESC="$(escape_yaml_str "$DESCRIPTION")"
YAML_TAGS="$(format_tags "$TAGS")"

cat > "$TARGET_FILE" <<EOF
---
title: "$ESCAPED_TITLE"
slug: "$SLUG"
date: $TIMESTAMP
draft: $DRAFT
tags: $YAML_TAGS
description: "$ESCAPED_DESC"
---

EOF

echo "Created: $TARGET_FILE"
echo "Preview: http://127.0.0.1:1313/posts/$SLUG/"

if [[ "$OPEN_EDITOR" == "true" ]]; then
  "${EDITOR:-vi}" "$TARGET_FILE"
fi
