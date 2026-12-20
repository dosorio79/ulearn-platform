FROM python:3.12-slim
ARG TARGETARCH
RUN set -eux; \
    case "$TARGETARCH" in \
        amd64) arch=x86_64; digest=7035608168e106375b36d0c818d537a889c51a8625fe7f8f7cad5e62b947c368 ;; \
        arm64) arch=aarch64; digest=83b13ab184a45b7d9a3b0e4b10eaebd50ad41e66cb16dcce8e60aa7be13ae399 ;; \
        *) echo "Unsupported architecture: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    python -c 'import sys, urllib.request; urllib.request.urlretrieve(sys.argv[1], "/tmp/uv.tar.gz")' "https://github.com/astral-sh/uv/releases/download/0.11.19/uv-${arch}-unknown-linux-gnu.tar.gz"; \
    printf '%s  %s\n' "$digest" /tmp/uv.tar.gz | sha256sum --check --strict -; \
    tar -xzf /tmp/uv.tar.gz -C /usr/local/bin --strip-components=1 "uv-${arch}-unknown-linux-gnu/uv"; \
    rm /tmp/uv.tar.gz
ENV UV_PYTHON_DOWNLOADS=never

# --- Python runtime settings ---
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV PYTHONPATH=/app

WORKDIR /app

# --- System dependencies ---
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

# --- Install Python dependencies ---
# Copy only dependency metadata first for better layer caching
COPY pyproject.toml uv.lock README.md ./
RUN uv sync --locked --no-dev --no-install-project
ENV PATH="/app/.venv/bin:$PATH"

# --- Copy application code ---
COPY app ./app

# --- Runtime ---
# Render will inject PORT; local/docker-compose defaults to 8000
EXPOSE 8000

CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000}"]
