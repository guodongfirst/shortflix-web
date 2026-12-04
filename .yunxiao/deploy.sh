#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

test -s release-payload/SHA256SUMS
(cd release-payload && sha256sum -c SHA256SUMS)
release_id=$(git rev-parse HEAD)
[[ "$release_id" =~ ^[0-9a-f]{40}$ ]] || { echo "Invalid commit" >&2; exit 2; }
: "${ECS_HOST:?ECS_HOST is required}"
: "${ECS_USER:?ECS_USER is required}"
: "${ECS_SSH_KEY_B64:?ECS_SSH_KEY_B64 is required}"
: "${ECS_KNOWN_HOSTS:?ECS_KNOWN_HOSTS is required}"
ECS_PORT=${ECS_PORT:-22}
ssh_dir=$(mktemp -d)
trap 'rm -rf "$ssh_dir"' EXIT
chmod 700 "$ssh_dir"
printf '%s' "$ECS_SSH_KEY_B64" | base64 --decode > "$ssh_dir/id_ed25519"
printf '%s\n' "$ECS_KNOWN_HOSTS" > "$ssh_dir/known_hosts"
chmod 600 "$ssh_dir/id_ed25519" "$ssh_dir/known_hosts"

ssh_opts=(
  -p "$ECS_PORT"
  -i "$ssh_dir/id_ed25519"
  -o UserKnownHostsFile="$ssh_dir/known_hosts"
  -o StrictHostKeyChecking=yes
  -o BatchMode=yes
  -o ConnectTimeout=20
  -o ConnectionAttempts=1
  -o ServerAliveInterval=10
  -o ServerAliveCountMax=3
  -o IPQoS=throughput
)
remote="/opt/shortflix/releases/$release_id/web"
upload() {
  ssh "${ssh_opts[@]}" "$ECS_USER@$ECS_HOST" "install -d -m 755 '$remote'"
  tar -C release-payload -cf - . | ssh "${ssh_opts[@]}" "$ECS_USER@$ECS_HOST" \
    "tar -C '$remote' -xf - && cd '$remote' && sha256sum -c SHA256SUMS && test -f index.html"
}
if ! upload; then
  echo "upload failed, retrying once" >&2
  sleep 5
  upload
fi

ssh -p "$ECS_PORT" -i "$ssh_dir/id_ed25519" -o UserKnownHostsFile="$ssh_dir/known_hosts" -o StrictHostKeyChecking=yes \
  -o BatchMode=yes -o ConnectTimeout=20 -o ConnectionAttempts=1 \
  -o ServerAliveInterval=10 -o ServerAliveCountMax=3 -o IPQoS=throughput \
  "$ECS_USER@$ECS_HOST" "sudo /usr/local/sbin/shortflix-release-web $release_id"
