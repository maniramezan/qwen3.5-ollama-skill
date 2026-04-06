# Qwen3.5 Ollama

An open-source agent skill for using Qwen 3.5 models through local Ollama.

This repo is set up as a **single-skill repository** with `SKILL.md` at the root so it works with both:

- `npx skills add ...`
- `skills.sh` repository discovery

## Repo Layout

- `SKILL.md`: the published skill
- `scripts/install-local.sh`: creates the local alias setup for `~/.agents` and `~/.claude`
- `docs/publishing.md`: checklist for publishing and `skills.sh`

## Install

### Install from `skills.sh` / `skills` CLI

Once the repo is public, users can install this skill directly with the `skills` CLI:

```bash
npx skills add maniramezan/qwen3.5-ollama-skill -g -a claude-code -a opencode -y
```

Or with the full GitHub URL:

```bash
npx skills add https://github.com/maniramezan/qwen3.5-ollama-skill -g -a claude-code -a opencode -y
```

To preview or discover the repository through the directory, see:

```text
https://skills.sh/maniramezan/qwen3.5-ollama-skill/qwen35-ollama
```

### Install from a local checkout

If you want to install the skill from this local repo through the shared skills ecosystem instead:

```bash
npx skills add . -g -a claude-code -a opencode -y
```

### Use this repo as the local source of truth

If you want your existing global setup to point at this repo as the source of truth:

```bash
./scripts/install-local.sh
```

That script will:

- point `~/.agents/skills/qwen35-ollama` at this repo
- point `~/.claude/skills/qwen35-ollama` at `~/.agents/skills/qwen35-ollama`
- back up any existing non-matching path before relinking

## Open-Source Setup

This repo is already structured for open-sourcing:

- root `SKILL.md` for single-skill discovery
- `MIT` license in the skill metadata and repo license file
- human-readable README for GitHub visitors
- publish/install notes for `skills.sh`

Recommended public repo name:

```text
qwen35-ollama-skill
```

## Make It Show Up On `skills.sh`

1. Push this repo to a public GitHub repository.
2. Keep `SKILL.md` at the repo root.
3. Verify install works:

```bash
npx skills add maniramezan/qwen3.5-ollama-skill -g -a claude-code -a opencode -y
```

4. Once the repo is public and installed through the `skills` CLI, it can be discovered/indexed by the `skills.sh` ecosystem.

`skills.sh` supports both repo shorthand and full GitHub URLs, so users should be able to install this skill with one command once the repo exists.
