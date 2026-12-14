#!/usr/bin/env bash
set -euo pipefail

agent_uid=${AGENT_UID:-$(id -u)}
agent_gid=${AGENT_GID:-$(id -g)}
claude_home=${CLAUDE_DOCKER_HOME:-${HOME}/.claude-docker}
agent_image=${AGENT_IMAGE:-agent-docker:0.1.0}
workspace_dir=$(pwd -P)

mkdir -p -m 700 -- "$claude_home"
if [[ ! -w $claude_home ]]; then
    echo "Claude Code state directory is not writable: $claude_home" >&2
    exit 1
fi

docker_args=(
    run --rm --interactive --tty
    --cap-drop ALL
    --security-opt no-new-privileges
    --user "${agent_uid}:${agent_gid}"
    --tmpfs "/tmp:rw,exec,nosuid,nodev,size=4g,uid=${agent_uid},gid=${agent_gid},mode=1777"
    --mount "type=bind,src=${workspace_dir},dst=/home/agent/workspace"
    --mount "type=bind,src=${claude_home},dst=/home/agent/.claude"
    --workdir /home/agent/workspace
    --env CLAUDE_CONFIG_DIR=/home/agent/.claude
    --env UV_CACHE_DIR=/tmp/uv-cache
    --env PATH=/home/agent/bin:/home/agent/.local/bin:/opt/venv/bin:/opt/elan/bin:/usr/local/bin:/usr/local/sbin:/usr/sbin:/usr/bin:/sbin:/bin
    --network bridge --hostname docker
    --entrypoint claude
)

# Request GPU access only when the host exposes an NVIDIA GPU.
if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi -L >/dev/null 2>&1; then
    docker_args+=(--gpus all)
fi

exec docker "${docker_args[@]}" "$agent_image" "$@"
