# Publishing Notes

## Goal

Keep this repo as the source of truth for `qwen35-ollama`, while making it installable through agent skill tooling and suitable for public open-source release.

## Current Strategy

This repo is structured as a **single-skill repo**:

- `SKILL.md` lives at the root
- global agent directories can symlink to this repo
- `skills.sh` / `npx skills add` can discover it directly from the repository root

That is the smallest setup that satisfies all of these at once:

- local development from one canonical repo
- global `.agents` / `.claude` references through aliases
- public GitHub installability
- future compatibility with `skills.sh`

## Local Alias Strategy

Use `scripts/install-local.sh`.

It makes the canonical path:

```text
~/.agents/skills/qwen35-ollama -> <this-repo>
```

And keeps Claude following the same shared path pattern already used by your other skills:

```text
~/.claude/skills/qwen35-ollama -> ../../.agents/skills/qwen35-ollama
```

## Public Repo Checklist

1. Create a public GitHub repo.
2. Push this repo as-is.
3. Keep `SKILL.md` at the top level.
4. Add a repo description that matches the skill summary.
5. Verify a clean install from GitHub using `npx skills add`.

## `skills.sh` Notes

The `skills` CLI discovers skills from repositories that contain valid `SKILL.md` files.

Relevant behavior from the current docs:

- root-level `SKILL.md` is a valid discovery location
- skills can be installed from `owner/repo` or full GitHub URLs
- `skills.sh` ranking/discovery is tied to the `skills` ecosystem and install telemetry

Practical result:

1. Publish the repo publicly.
2. Install it using `npx skills add https://github.com/<owner>/<repo>`.
3. Share that install command.
4. As it is used through the CLI, it becomes eligible for discovery in the broader `skills.sh` ecosystem.

## If This Repo Later Hosts More Skills

If you expand beyond one skill, move to a multi-skill structure:

```text
skills/
  qwen35-ollama/
    SKILL.md
```

At that point, install commands can use `--skill qwen35-ollama` explicitly.

For now, root `SKILL.md` is the simplest correct choice.
