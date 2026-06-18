# Running Claude Code on NCSU Hazel (HPC)

Reconstructed 2026-06-17 from shell history after the original env in
`/share/maize/frodrig4/...` was wiped (purgeable shared scratch).
**This copy lives in the repo so it survives the next wipe.**

## Durable location (decided)

Env prefix: `/rsstu/users/r/rrellan/tlaloc/frodrig4/conda/env/claude-code`

Why here and not the old spot:
- `/share/$GROUP/$USER` (was `/share/maize/frodrig4`) is purgeable shared scratch — it got erased.
- `~/` is too small (~1 GB quota) for `node_modules`.
- `/usr/local/usrapps/maize` is over its inode quota — avoid.
- `/rsstu/users/r/rrellan/` is persistent NetApp, has space, and has **no Linux inode quota**.
  Caveat: it's NFS, so `node` startup is a little slower. Acceptable for persistence.

## One-time build

```bash
# load the system conda
source /usr/local/apps/miniconda20240526/etc/profile.d/conda.sh

# env with just Node.js (claude-code itself comes from npm, not conda)
conda create -p /rsstu/users/r/rrellan/tlaloc/frodrig4/conda/env/claude-code -c conda-forge nodejs -y

# activate and install the CLI globally into this env's node
conda activate /rsstu/users/r/rrellan/tlaloc/frodrig4/conda/env/claude-code
npm install -g @anthropic-ai/claude-code

# verify
claude --version
```

## Every login

```bash
source /usr/local/apps/miniconda20240526/etc/profile.d/conda.sh
conda activate /rsstu/users/r/rrellan/tlaloc/frodrig4/conda/env/claude-code
claude                 # or: claude --resume <session-id>
```

Optional convenience — add an alias to `~/.bashrc` so you don't retype the activation:

```bash
alias claude-env='source /usr/local/apps/miniconda20240526/etc/profile.d/conda.sh && conda activate /rsstu/users/r/rrellan/tlaloc/frodrig4/conda/env/claude-code'
```

Then just `claude-env && claude`.

## Updating Claude Code later

```bash
conda activate /rsstu/users/r/rrellan/tlaloc/frodrig4/conda/env/claude-code
npm update -g @anthropic-ai/claude-code
```

## Notes

- One shared env for ALL projects — Claude Code is a tool, not a per-project dependency.
  Per-project behavior (settings, permissions, `.claude/`, MCP) lives in each repo's working tree.
- This env is just `node` + `@anthropic-ai/claude-code`. Nothing project-specific inside it.
