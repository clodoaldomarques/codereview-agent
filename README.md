# Code Review Agent

> Experimental Go-based API for AI-assisted code review using a locally hosted LLM with Ollama.

## Overview

Code Review Agent is a small Go application created to explore the integration between backend services and local Large Language Models (LLMs).

The application exposes an HTTP API that receives source code and sends it to a locally running Ollama model, generating suggestions for code improvements or simple unit tests.

The project was created as a practical experiment in applying Generative AI to software engineering workflows.

## Architecture

The application follows a simple request/response architecture:

```text
                    HTTP Client
                         │
                         │ POST /review
                         ▼
                ┌──────────────────┐
                │  Code Review API │
                │                  │
                │       Go         │
                └────────┬─────────┘
                         │
                         │ Prompt
                         ▼
                ┌──────────────────┐
                │      Ollama      │
                │                  │
                │ qwen2.5-coder    │
                │      1.5b        │
                └────────┬─────────┘
                         │
                         │ Generated response
                         ▼
                ┌──────────────────┐
                │   Review Result  │
                └──────────────────┘
```

The application uses Ollama as a local LLM runtime, avoiding the need to send source code to an external AI API.

## How It Works

The review flow consists of the following steps:

```text
1. Client sends source code
          │
          ▼
2. HTTP handler validates JSON
          │
          ▼
3. Application builds a review prompt
          │
          ▼
4. Prompt is sent to Ollama
          │
          ▼
5. Local LLM generates the response
          │
          ▼
6. API returns the review as JSON
```

The application currently specializes the prompt for Go code and asks the model to either suggest improvements or generate a simple unit test.

## API

### `POST /review`

Receives source code for analysis.

#### Request

```json
{
  "code": "func sum(a int, b int) int { return a + b }",
  "language": "go"
}
```

#### Response

```json
{
  "review": "..."
}
```

The generated review is returned as a JSON response.

## Prompt Engineering

The application builds a contextual prompt before sending the request to the model.

The current prompt instructs the model to behave as a Go code-review specialist and to:

- Analyze the provided code
- Suggest improvements
- Generate a simple unit test when appropriate

This provides a simple foundation for experimenting with prompt engineering applied to software development.

## Local AI

The project uses [Ollama](https://ollama.com/) as the local LLM runtime.

The configured model is:

```text
qwen2.5-coder:1.5b
```

The model name is currently hardcoded in `main.go`; Docker Compose downloads
`${OLLAMA_MODEL:-qwen2.5-coder:1.5b}` via the `ollama-pull` service. If you change
`OLLAMA_MODEL` in `.env`, update the hardcoded model in `main.go` too until the
model name is wired through configuration.

Using a locally hosted model provides several advantages for experimentation:

- No external AI API is required
- Source code remains in the local environment
- No API key is required for the model
- Development can be performed offline after the model is available
- Different models can be evaluated locally

## Technology Stack

| Technology | Purpose |
|---|---|
| Go | Backend/API implementation |
| Go `net/http` | HTTP server and handler |
| `github.com/ollama/ollama/api` | Official Ollama Go client (`api.ClientFromEnvironment` respects `OLLAMA_HOST`) |
| Ollama | Local LLM runtime |
| Qwen2.5-Coder 1.5B | Code-oriented language model (hardcoded in `main.go` as `qwen2.5-coder:1.5b`) |
| JSON | API request/response format |
| Docker / Docker Compose | Containerized API, Ollama runtime and model pull |
| Make | Local commands (`make run`, `make up`, `make down`, logs, tests) |
| `.env` | Environment variables read by Compose / `make run` (`OLLAMA_MODEL`, `OLLAMA_HOST`) |

## Project Structure

```text
codereview-agent/
│
├── main.go                   # HTTP server, request model, prompt and Ollama call
├── go.mod
├── go.sum
├── Makefile                  # docker-up/down/logs, run and test targets
├── docker-compose.yaml       # Ollama, ollama-pull and codereview-agent services
├── .env.example              # OLLAMA_MODEL and OLLAMA_HOST defaults
├── .dockerignore
├── scripts/
│   └── docker/
│       └── Dockerfile        # multi-stage build for the API image
└── README.md
```

### `main.go`

Contains:

- HTTP server on `:8080` with `POST /review`
- Request/response structs
- `callOllama` using the Ollama Go client (`api.ClientFromEnvironment()` + `Generate`)
- Prompt construction (Portuguese Go-specialist prompt)
- Review handler with JSON validation and error responses

The model name is still hardcoded to `qwen2.5-coder:1.5b` in `callOllama`, while the Compose `ollama-pull` service downloads `${OLLAMA_MODEL:-qwen2.5-coder:1.5b}`.

### `scripts/docker/Dockerfile`

Multi-stage image build: `golang:1.27.1-alpine` builds the binary; `alpine:3.20` runs it with CA certificates and `EXPOSE 8080`. `docker-compose.yaml` builds this image as `clodoaldomarques/codereview-agent:local`.

### `docker-compose.yaml` and `Makefile`

Compose starts `ollama`, a one-shot `ollama-pull` service that downloads the configured model into the `ollama-models` volume, and `codereview-agent` (published on `:8080`, with `OLLAMA_HOST=http://ollama:11434`). `codereview-agent` waits for `ollama-pull` to complete. The Makefile wraps Compose (`make up`, `make down`, `make logs service=...`) and runs `go run main.go` for host development.

The minimal structure keeps the experiment focused on the interaction between the HTTP API and the local LLM.

## Getting Started

### Requirements

- Go 1.26.1+ (see `go.mod`; the Docker image builds with Go 1.27.1)
- Ollama
- Docker / Docker Compose (optional, for the containerized stack)
- Make (optional, wraps the run/Compose commands)

### Clone

```bash
git clone https://github.com/clodoaldomarques/codereview-agent.git
cd codereview-agent
```

### Install dependencies

```bash
go mod download
```

### Install and start Ollama

Install Ollama according to your operating system and make sure the Ollama service is running.

Pull the configured model:

```bash
ollama pull qwen2.5-coder:1.5b
```

### Run the application

```bash
cp .env.example .env
make run
```

The API starts on:

```text
http://localhost:8080
```

## Docker Compose

The API and Ollama can be started together with Docker Compose:

```bash
cp .env.example .env
make up
```

This starts:

| Service | URL |
|---|---|
| Code Review Agent | http://localhost:8080 |
| Ollama | http://localhost:11434 |

The `ollama-pull` service downloads the configured model (`OLLAMA_MODEL`, default `qwen2.5-coder:1.5b`) before the API starts, and the `ollama-models` volume persists it between runs. The first `make up` can take a while because the model is around 1 GB. Since `main.go` still hardcodes `qwen2.5-coder:1.5b`, keep `OLLAMA_MODEL` at that value unless you also update the Go code.

If a local Ollama is already using port `11434`, stop it or change the published port in `docker-compose.yaml`. NVIDIA GPU usage is available as a commented block in the compose file.

Use `make down` to stop everything and delete the model volume.

## Testing the API

Using `curl`:

```bash
curl -X POST http://localhost:8080/review \
  -H "Content-Type: application/json" \
  -d '{
    "code": "func sum(a int, b int) int { return a + b }",
    "language": "go"
  }'
```

The service will send the code to the local Ollama model and return the generated review.

## Design Decisions

### Why Ollama?

Ollama provides a simple way to run LLMs locally.

For a code-review experiment, local inference also allows source code to remain inside the development environment.

### Why Go?

The project was implemented in Go to explore how a Go backend can integrate directly with a local LLM runtime.

The application uses the Ollama Go client rather than communicating with the runtime through manually constructed HTTP requests.

### Why a simple HTTP API?

Using an HTTP interface makes the experiment easy to integrate with other developer tools in the future.

Potential clients could include:

- IDE extensions
- CLI tools
- Git hooks
- CI/CD pipelines
- GitHub integrations
- Pull Request automation

## Current Limitations

This project is intentionally small and experimental.

The current implementation:

- Focuses on Go code review (the `language` request field is accepted but the prompt is Go-specific)
- Uses a single model hardcoded in `main.go` (`qwen2.5-coder:1.5b`)
- Has no automated tests yet (`make test` runs `go test ./...`)
- Does not persist reviews
- Does not integrate directly with GitHub Pull Requests
- Does not perform static analysis independently
- Does not maintain repository-level context
- Does not provide authentication
- Does not provide streaming responses
- Does not orchestrate multiple AI agents

These limitations provide opportunities for future experimentation.

## Future Improvements

Possible next steps include:

### Repository-aware reviews

Instead of reviewing isolated code snippets, provide repository context to the model.

```text
Repository
    │
    ├── Source files
    ├── Tests
    ├── Configuration
    └── Documentation
             │
             ▼
        Context Builder
             │
             ▼
            LLM
```

### GitHub Integration

Automatically review Pull Requests and publish the generated feedback as PR comments.

### Static Analysis

Combine deterministic static analysis with LLM-based analysis:

```text
             Source Code
                  │
          ┌───────┴────────┐
          │                │
          ▼                ▼
   Static Analysis        LLM
          │                │
          └───────┬────────┘
                  ▼
           Review Aggregator
                  │
                  ▼
            Final Report
```

### Structured Findings

Instead of returning free-form text, return structured findings containing:

- Severity
- File
- Line
- Category
- Description
- Suggested fix

### Automated Tests

Add automated tests for:

- HTTP handlers
- Request validation
- Prompt construction
- Ollama integration
- Error handling

### Model Configuration

Allow the model to be selected through configuration (for example `OLLAMA_MODEL`)
instead of hard-coding it in `main.go`, keeping it aligned with the Compose
`ollama-pull` service.

## Engineering Concepts

This project demonstrates practical experimentation with:

- Go backend development
- HTTP APIs
- Large Language Models
- Generative AI
- Local AI inference
- Prompt engineering
- AI-assisted software development
- API integration
- Developer tooling

## Project Status

This project is an experimental proof of concept created to explore the integration of Go backend services with locally hosted Large Language Models.

It is intentionally kept small so that new AI-assisted software engineering concepts can be explored incrementally.

## Author

**Clodoaldo Marques**

Backend Software Engineer focused on Go, Microservices, Distributed Systems, Cloud-Native architectures and emerging AI-assisted development technologies.

- GitHub: https://github.com/clodoaldomarques
- LinkedIn: https://www.linkedin.com/in/clodoaldomarques/