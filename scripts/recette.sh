#!/usr/bin/env bash
set -u

cd "$(dirname "$0")/.."
[[ -f .env ]] && { set -a; source .env; set +a; }

export AWS_ACCESS_KEY_ID="${S3_ACCESS_KEY:-${AWS_ACCESS_KEY_ID:-}}"
export AWS_SECRET_ACCESS_KEY="${S3_SECRET_ACCESS_KEY:-${AWS_SECRET_ACCESS_KEY:-}}"
export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}"

VM_IP="${VM_IP:-192.168.56.104}"
VM_USER="${VM_USER:-ops}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/id_ed25519}"
SSH_OPTS=(-i "$SSH_KEY" -o BatchMode=yes -o StrictHostKeyChecking=no -o ConnectTimeout=5)

LB="${LB:-http://localhost:8088}"
S3="${S3:-http://localhost:9000}"
FAIL=0

ok()   { printf "[OK] %s\n" "$1"; }
ko()   { printf "[KO] %s\n" "$1"; FAIL=$((FAIL + 1)); }
chk()  { if eval "$2"; then ok "$1"; else ko "$1"; fi; }
vm()   { ssh "${SSH_OPTS[@]}" "${VM_USER}@${VM_IP}" "$@"; }
http() { curl -s -m 5 -o /dev/null -w '%{http_code}' "$@"; }
post() { curl -s -m 5 -X POST "$LB/commission" -H 'Content-Type: application/json' -d "$1"; }
s3cli(){ command aws --endpoint-url "$S3" "$@"; }

echo "== IaaS =="
chk "vitrine nginx" "curl -s -m 5 http://$VM_IP | grep -qi dantokpa"
chk "ufw actif" "vm 'sudo ufw status' | grep -q 'Status: active'"
chk "SSH sans mot de passe" "vm 'sudo sshd -T' | grep -qi '^passwordauthentication no'"

echo "== PaaS =="
N=$(for i in $(seq 1 12); do curl -s -m 3 "$LB/info" | jq -r .hote; done | sort -u | wc -l)
chk "$N hotes distincts (3 attendus)" "[ \"$N\" -ge 3 ]"

echo "== FaaS =="
R1=$(post '{"montant_xof":10000}' | jq -r .net_commercante)
chk "10000 -> net 9650 (obtenu $R1)" "[ \"$R1\" = \"9650\" ]"
R2=$(post '{"montant_xof":2000}' | jq -r .net_commercante)
chk "2000 -> net 1905 (obtenu $R2)" "[ \"$R2\" = \"1905\" ]"

echo "== Objet =="
echo "recette" > /tmp/recette.txt
s3cli s3 mb s3://photos >/dev/null 2>&1 || true
s3cli s3 mb s3://commandes >/dev/null 2>&1 || true
chk "depot S3" "s3cli s3 cp /tmp/recette.txt s3://photos/recette.txt >/dev/null 2>&1"
chk "bucket prive (403)" "[ \"\$(http $S3/photos/recette.txt)\" = \"403\" ]"
U=$(s3cli s3 presign s3://photos/recette.txt --expires-in 4)
chk "URL pre-signee valide" "[ \"\$(http \"$U\")\" = \"200\" ]"
sleep 6
chk "URL pre-signee expiree" "[ \"\$(http \"$U\")\" = \"403\" ]"

echo "== SaaS =="
chk "/meteo repond 200" "[ \"\$(http $LB/meteo)\" = \"200\" ]"

echo
if [ "$FAIL" -eq 0 ]; then
  echo "RECETTE REUSSIE"
else
  echo "RECETTE: $FAIL controle(s) en echec"
fi
exit "$FAIL"
