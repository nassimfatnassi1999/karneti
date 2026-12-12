COMPOSE      := docker compose -f infra/docker-compose.yml --env-file infra/.env
COMPOSE_PROD := docker compose -f infra/docker-compose.prod.yml --env-file infra/.env.prod

.PHONY: dev down logs clean prod-deploy prod-down prod-logs

# --- Local: backend + PostgreSQL + mailpit in containers ---
dev: infra/.env
	$(COMPOSE) up -d --build --wait
	@echo "Backend: http://localhost:8080  |  Mailpit: http://localhost:8025"

down:
	$(COMPOSE) down

logs:
	$(COMPOSE) logs -f backend

clean:
	$(COMPOSE) down -v

# --- VPS: backend + PostgreSQL behind the host's nginx (infra/nginx-karneti.conf.example) ---
prod-deploy: infra/.env.prod
	git pull --ff-only
	$(COMPOSE_PROD) up -d --build --wait
	@echo "Backend on 127.0.0.1:$$(grep '^BACKEND_PORT=' infra/.env.prod | cut -d= -f2) (proxied by nginx)"

prod-down:
	$(COMPOSE_PROD) down

prod-logs:
	$(COMPOSE_PROD) logs -f backend

# First run only: env file with random secrets (never committed, see .gitignore).
# Prod still needs KARNETI_DOMAIN and SMTP_* filled in: compose stops with a message until they are.
infra/.env infra/.env.prod:
	sed -e "s|^DB_PASSWORD=.*|DB_PASSWORD=$$(openssl rand -hex 16)|" \
	    -e "s|^KARNETI_JWT_SECRET=.*|KARNETI_JWT_SECRET=$$(openssl rand -hex 32)|" \
	    -e "s|^KARNETI_OTP_PEPPER=.*|KARNETI_OTP_PEPPER=$$(openssl rand -hex 16)|" \
	    infra/.env.example > $@
	chmod 600 $@
