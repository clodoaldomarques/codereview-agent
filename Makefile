docker-up:
	docker compose up -d --build

docker-down:
	docker compose down -v

docker-logs:
	docker compose logs -f $(service)

up: docker-up

down: docker-down

logs:
	docker compose logs $(service)

run:
	@set -a; [ -f .env ] && . ./.env; set +a; go run main.go

test:
	go test ./...

.PHONY: docker-up docker-down docker-logs up down logs run test
