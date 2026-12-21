FROM ghcr.io/astral-sh/uv:python3.14-bookworm-slim

WORKDIR /app

ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy

# Instala apenas as dependencias (camada cacheavel enquanto o lock nao muda).
COPY pyproject.toml uv.lock README.md ./
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-dev --no-install-project

# Codigo e arquivos de entrada padrao; em uso real monte input/ via volume
# (veja os exemplos com -v "$PWD/input:/app/input" no README).
COPY main.py pubsub.py ./
COPY input ./input

CMD ["uv", "run", "--no-sync", "main.py"]
