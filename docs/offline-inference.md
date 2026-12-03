# Offline inference (bundled Ollama)

Saint Nick ships with a local **Ollama** inference container so the platform runs with **no LLM
API key and no outbound connection**. It is the default LLM provider; you can switch to a hosted
Anthropic/OpenAI-compatible endpoint any time in **North Pole → LLM**.

## How it works

`docker compose up` starts four services (see [docker-compose.yml](../docker-compose.yml)):

| Service | Role |
| --- | --- |
| `saintnick` | the app + embedded UI, published on `${SANTA_BIND_ADDR:-0.0.0.0}:8787` |
| `saintnick-runner` | sandboxed per-task agent executor |
| `postgres` | storage |
| `ollama` | **offline** inference, reachable only at `http://ollama:11434` |

Two things make inference offline:

1. **The model is baked into the image.** [`Dockerfile.ollama`](../Dockerfile.ollama) starts an
   Ollama server at build time and `ollama pull`s the model into the image, so the running
   container never needs to download anything.
2. **The container has no route to the internet.** The `ollama` service is attached **only** to
   the `ollama-net` network, which is declared `internal: true`. Docker gives that network no
   gateway to the outside, so the container can talk to the `saintnick` app and nothing else.

The app is wired to it by default (in `docker-compose.yml` and `.env.example`):

```
SANTA_LLM_PROVIDER=ollama
SANTA_LLM_BASE_URL=http://ollama:11434
SANTA_LLM_MODEL=qwen2.5:7b
SANTA_LLM_PRIVATE_ENDPOINTS=ollama:11434   # lets the model-list fetch reach the private host
```

## Change the bundled model

The model is a build arg. Set `SANTA_OLLAMA_MODEL` in `.env` (and `SANTA_LLM_MODEL` to match),
then rebuild the image:

```bash
# .env
SANTA_OLLAMA_MODEL=qwen2.5:7b
SANTA_LLM_MODEL=qwen2.5:7b
```

```bash
docker compose build ollama
docker compose up -d
```

To pull a model **after** the fact instead of baking it in, build with `SANTA_OLLAMA_MODEL=`
(empty) to skip the bake, then — once, while the container still has network — run:

```bash
docker compose run --rm ollama ollama pull qwen2.5:7b
```

(The pulled model persists in the `ollama-models` volume.)

## GPU acceleration (optional)

CPU works by default. `qwen2.5:7b` fits comfortably in ~12 GB of VRAM. On a host with the
**NVIDIA Container Toolkit**, bring the stack up with the GPU overlay:

```bash
docker compose -f docker-compose.yml -f docker-compose.gpu.yml up -d --build
```

## Use a hosted provider instead

Offline Ollama is only the default. To use Anthropic, OpenAI, or any OpenAI-compatible gateway,
open **North Pole → LLM** and add a profile with your key — or set `ANTHROPIC_API_KEY` /
`OPENAI_API_KEY` / `SANTA_LLM_*` in `.env`. A task's LLM config chain can mix providers and fail
over between them.

## Verify it is offline

```bash
# the ollama container is on the internal net only (no gateway to the internet)
docker inspect "$(docker compose ps -q ollama)" \
  --format '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}'
# -> <project>_ollama-net   (and nothing else)

# the app can reach it and the model is present
docker compose exec saintnick wget -qO- http://ollama:11434/api/tags
```

## Troubleshooting

- **First build is slow / large.** Expected: the build pulls the model (~4.7 GB for
  `qwen2.5:7b`). Subsequent starts reuse the baked image and the `ollama-models` volume.
- **"model not found" at runtime.** The bake was skipped (empty `SANTA_OLLAMA_MODEL`) and no
  manual pull was done. Run the `docker compose run --rm ollama ollama pull …` step above while
  the container still has network, or rebuild with the model name set.
- **Switched models but the app still uses the old one.** Set `SANTA_LLM_MODEL` to match
  `SANTA_OLLAMA_MODEL` and restart, or pick the model in **North Pole → LLM**.
