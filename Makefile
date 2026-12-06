agent = codereview-agent
repository = clodoaldomarques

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

build:
	docker build -t $(repository)/$(agent):$(version) -f scripts/docker/Dockerfile .
	docker tag $(repository)/$(agent):$(version) $(repository)/$(agent):latest

push:
	docker push $(repository)/$(agent):$(version)
	docker push $(repository)/$(agent):latest

publish: build push

version:
	docker images | grep $(agent)

test:
	go test ./...

.PHONY: docker-up docker-down docker-logs up down logs run build push publish version test
