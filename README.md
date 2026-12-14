# Agent Docker

`agent-docker:0.1.0` includes the Codex and Claude Code terminal CLIs and a
shared development toolchain.

Requires an x86-64 machine with Docker running Linux containers. Run the Bash
scripts on Linux or in an Ubuntu WSL 2 terminal on Windows. Native PowerShell
and Windows containers are not supported.

On Windows, install Docker Desktop with the WSL 2 backend and enable integration
with your Ubuntu distribution. Clone this repository and your projects into the
WSL Linux filesystem (for example, `~/projects`), rather than `/mnt/c`, for better
filesystem performance and Unix permissions. Enable host networking in Docker
Desktop's Settings > Resources > Network for the Codex login command below.

GPU access is optional. On Linux it requires an NVIDIA driver and NVIDIA
Container Toolkit. On Windows it requires a compatible NVIDIA Windows driver
and Docker Desktop's WSL 2 backend. The launcher requests GPU access when
`nvidia-smi` is available and detects a GPU.

Build and authenticate from this directory:

```bash
./build-image.sh
./run-codex.sh login
./run-claude.sh auth login
```

For Claude Code login, open the URL printed in the terminal in your host
browser and paste the sign-in code back into the terminal if prompted.

Add the launchers to `PATH`, then choose one from your project directory.

```bash
mkdir -p "$HOME/.local/bin"
ln -s "$PWD/run-codex.sh" "$HOME/.local/bin/run-codex.sh"
ln -s "$PWD/run-claude.sh" "$HOME/.local/bin/run-claude.sh"
cd /path/to/project
run-codex.sh   # Start an interactive Codex session.
run-claude.sh  # Start an interactive Claude Code session.
```

Each launcher passes additional arguments to its command. For example,
`run-claude.sh --continue` continues a Claude Code conversation, and
`run-bash.sh -c 'codex --version && claude --version'` checks both installed
versions. Set `AGENT_IMAGE` to use a different image. `run-codex.sh` also
supports `CODEX_IMAGE`, which takes precedence.

All launchers mount your project at `/home/codex/workspace`. Codex stores
credentials and session state in `~/.codex-docker/`, and Claude Code uses
`~/.claude-docker/`. Each agent launcher mounts its own directory, and
`run-bash.sh` mounts both. Use `CODEX_DOCKER_HOME` and `CLAUDE_DOCKER_HOME`
to select different state directories.

The image seeds each container's writable home from this repository's
`home/` directory. The build excludes agent state. Other home directory changes
are discarded when the container is removed.

The launchers run as your host user, drop all capabilities, and enable
`no-new-privileges`. Docker's default AppArmor and seccomp policies apply
where supported. Containers use their default timezone. Interactive Codex
launches use `--no-daemon` and run with unrestricted access inside the
container. Claude Code uses its own permission settings. Both interactive
launchers can run in tmux panes.

Tools include Python, PyTorch with CUDA 12.6, pytest, uv, Lean, Lake, Mathlib,
Comparator, Vampire, CaDiCaL, LaTeX, and OCR. In a container shell:

```bash
python script.py
lean Proof.lean
lean-mathlib.sh ProofWithMathlib.lean
lake build
```

Lean and Mathlib are pinned to v4.36.0. Comparator and the matching `leanexport`
are included in the Lean toolchain, but `lake comparator` and `lake check` depend
on a nested Bubblewrap sandbox that may be blocked by Docker's default security
settings. These commands are not part of the supported container workflow.
