#!/usr/bin/env bash

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
skill_name="qwen35-ollama"

agents_dir="$HOME/.agents/skills"
claude_dir="$HOME/.claude/skills"
agents_link="$agents_dir/$skill_name"
claude_link="$claude_dir/$skill_name"

mkdir -p "$agents_dir" "$claude_dir"

link_with_backup() {
  local path="$1"
  local target="$2"

  if [ -L "$path" ] && [ "$(readlink "$path")" = "$target" ]; then
    printf 'Already linked: %s -> %s\n' "$path" "$target"
    return
  fi

  if [ -e "$path" ] || [ -L "$path" ]; then
    local backup_path="${path}.backup-$(date +%Y%m%d%H%M%S)"
    mv "$path" "$backup_path"
    printf 'Backed up: %s -> %s\n' "$path" "$backup_path"
  fi

  ln -s "$target" "$path"
  printf 'Linked: %s -> %s\n' "$path" "$target"
}

link_with_backup "$agents_link" "$repo_root"
link_with_backup "$claude_link" "../../.agents/skills/$skill_name"

printf '\nSource of truth: %s\n' "$repo_root"
