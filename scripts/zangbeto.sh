#!/usr/bin/env bash
set -u

cd "$(dirname "$0")/.."
[[ -f .env ]] && { set -a; source .env; set +a; }

VM_IP="${VM_IP:-192.168.56.104}"
VM_USER="${VM_USER:-ops}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/id_ed25519}"
SSH_OPTS=(-i "$SSH_KEY" -o BatchMode=yes -o StrictHostKeyChecking=no -o ConnectTimeout=5)

vm() {
  ssh "${SSH_OPTS[@]}" "${VM_USER}@${VM_IP}" "$@"
}

ACTION="${1:-$((RANDOM % 6))}"

case "$ACTION" in
  0) CMD="vm 'sudo systemctl stop nginx'" ;;
  1) CMD="docker stop \$(docker ps -q -f name=platform-app | head -n 1)" ;;
  2) CMD="vm 'sudo fallocate -l 4G /var/tmp/zangbeto.bin'" ;;
  3) CMD="vm 'sudo ufw insert 1 deny 80/tcp'" ;;
  4) CMD="docker pause \$(docker ps -q -f name=platform-commission | head -n 1)" ;;
  5) CMD="docker stop \$(docker ps -q -f name=platform-minio | head -n 1)" ;;
  *) echo "Action invalide: $ACTION (0..5)"; exit 1 ;;
esac

echo "$(date +%T) Zangbeto frappe (action $ACTION) : $CMD"
eval "$CMD"
