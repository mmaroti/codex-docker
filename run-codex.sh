#!/usr/bin/env bash
set -euo pipefail

agent_uid=${AGENT_UID:-$(id -u)}
agent_gid=${AGENT_GID:-$(id -g)}
codex_home=${CODEX_DOCKER_HOME:-${HOME}/.codex-docker}
codex_image=${CODEX_IMAGE:-${AGENT_IMAGE:-agent-docker:0.1.0}}
workspace_dir=$(pwd -P)

mkdir -p -- "$codex_home"
if [[ ! -w $codex_home ]]; then
    echo "Codex state directory is not writable: $codex_home" >&2
    exit 1
fi

docker_args=(
    run --rm --interactive --tty
    --cap-drop ALL
    --security-opt no-new-privileges
    --user "${agent_uid}:${agent_gid}"
    --tmpfs "/tmp:rw,exec,nosuid,nodev,size=4g,uid=${agent_uid},gid=${agent_gid},mode=1777"
    --mount "type=bind,src=${workspace_dir},dst=/home/agent/workspace"
    --mount "type=bind,src=${codex_home},dst=/home/agent/.codex"
    --workdir /home/agent/workspace
    --env CODEX_HOME=/home/agent/.codex
    --env UV_CACHE_DIR=/tmp/uv-cache
    # Codex tool shells may replace the image PATH, so pass the required paths
    # explicitly at container start as well.
    --env PATH=/home/agent/bin:/home/agent/.local/bin:/opt/venv/bin:/opt/elan/bin:/usr/local/bin:/usr/local/sbin:/usr/sbin:/usr/bin:/sbin:/bin
    --entrypoint codex
)

# Request GPU access only when the host exposes an NVIDIA GPU.
if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi -L >/dev/null 2>&1; then
    docker_args+=(--gpus all)
fi

if [[ ${1:-} == login ]]; then
    docker_args+=(--network host "$codex_image" "$@")
else
    docker_args+=(--network bridge --hostname docker "$codex_image" --no-daemon --sandbox danger-full-access --ask-for-approval never "$@")
fi

exec docker "${docker_args[@]}"
