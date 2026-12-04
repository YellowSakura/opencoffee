FROM ghcr.io/astral-sh/uv:python3.15-trixie-slim

ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    PYTHONUNBUFFERED=1 \
    TQDM_DISABLE=1 \
    TZ=Europe/Rome \
    PATH="/app/.venv/bin:$PATH"

# tzdata is needed by the entrypoint to know the local time in $TZ
# (the Railway cron only works in UTC, without daylight saving time).
RUN apt-get update \
    && apt-get install -y --no-install-recommends tzdata \
    && rm -rf /var/lib/apt/lists/*

# Unprivileged user that runs OpenCoffee. The container starts as root only
# so that the entrypoint can fix the ownership of the volume (Railway mounts
# it as root), then it drops privileges to this user.
RUN useradd --system --no-create-home --shell /usr/sbin/nologin --uid 10001 opencoffee

# The working directory must be /app: locales are resolved
# relative to the current directory.
WORKDIR /app

COPY pyproject.toml uv.lock ./
RUN uv sync --locked --no-install-project

COPY README.md LICENSE ./
COPY opencoffee ./opencoffee
RUN uv sync --locked

COPY docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
