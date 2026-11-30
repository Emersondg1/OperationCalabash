SHELL := /bin/bash
COMPOSE := docker compose -f platform/docker-compose.yml --env-file .env
VM_IP ?= 192.168.56.104
VM_USER ?= ops
SSH_KEY ?= $(HOME)/.ssh/id_ed25519

.PHONY: help up down ps logs buckets recette chaos supervise status clean-check

help:
	@echo "Cibles disponibles :"
	@echo "  make up         - Demarrer la pile Docker avec 3 replicas de app"
	@echo "  make down       - Arreter la pile Docker"
	@echo "  make ps         - Afficher l'etat des conteneurs et du reseau/volume"
	@echo "  make logs       - Afficher les derniers logs de la pile"
	@echo "  make buckets    - Creer les buckets S3 commandes et photos"
	@echo "  make recette    - Executer ./scripts/recette.sh"
	@echo "  make chaos      - Lancer ./scripts/zangbeto.sh (optionnel: A=0..5)"
	@echo "  make supervise  - Lancer ./scripts/supervise.sh en avant-plan"
	@echo "  make status     - Verifier l'etat de la pile locale et de la VM"
	@echo "  make clean-check- Verifier qu'aucun secret n'est suivi par Git"

up:
	@set -a; [ -f .env ] && source .env; set +a
	@docker network inspect calabash-net >/dev/null 2>&1 || docker network create calabash-net
	@docker volume inspect minio-data >/dev/null 2>&1 || docker volume create minio-data
	@DOCKER_BUILDKIT=0 $(COMPOSE) up -d --build --scale app=3

down:
	@$(COMPOSE) down

ps:
	@$(COMPOSE) ps

logs:
	@$(COMPOSE) logs --tail=30

buckets:
	@set -a; [ -f .env ] && source .env; set +a; \
	export AWS_ACCESS_KEY_ID="$$S3_ACCESS_KEY"; \
	export AWS_SECRET_ACCESS_KEY="$$S3_SECRET_KEY"; \
	export AWS_DEFAULT_REGION="$${AWS_DEFAULT_REGION:-us-east-1}"; \
	aws configure set default.s3.addressing_style path >/dev/null 2>&1 || true; \
	aws --endpoint-url http://localhost:9000 s3 mb s3://commandes 2>/dev/null || true; \
	aws --endpoint-url http://localhost:9000 s3 mb s3://photos 2>/dev/null || true; \
	aws --endpoint-url http://localhost:9000 s3 ls

recette:
	@./scripts/recette.sh

chaos:
	@./scripts/zangbeto.sh $(if $(A),$(A),)

supervise:
	@./scripts/supervise.sh 15

status:
	@echo "== Conteneurs Docker =="
	@$(COMPOSE) ps
	@echo "== Supervision locale =="
	@pgrep -af "supervise.sh" || echo "supervise.sh non actif en arriere-plan"
	@echo "== Etat VM ($(VM_USER)@$(VM_IP)) =="
	@ssh -i "$(SSH_KEY)" -o BatchMode=yes -o StrictHostKeyChecking=no -o ConnectTimeout=5 "$(VM_USER)@$(VM_IP)" \
		"systemctl is-active nginx ufw calabash-sante.timer; df -h /"

clean-check:
	@git status -s
	@git ls-files | grep -E '(^|/)\.env$$|\.pem$$|\.key$$|id_ed25519' || echo "OK: aucun fichier sensible suivi par Git"
