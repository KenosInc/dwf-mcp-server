# Stage 1: builder — installs the package and dependencies from uv.lock
FROM python:3.14-slim AS builder

WORKDIR /app

RUN pip install --no-cache-dir uv

# uv defaults to symlinks; copy is required when the .venv is later moved
# across stages (the symlink targets disappear in the runtime image).
ENV UV_LINK_MODE=copy

COPY pyproject.toml uv.lock README.md ./
COPY src/ src/

# `--frozen` aborts if uv.lock is out of date relative to pyproject.toml.
# `--no-dev` excludes dev / test dependencies from the runtime image.
# `--no-editable` installs the project as a built wheel rather than an
# editable install pointing at /app/src — without it, the runtime stage
# (which only copies /app/.venv) would import-fail because the .pth file
# would reference a missing /app/src directory.
RUN uv sync --frozen --no-dev --no-editable

# Stage 2: runtime — minimal image without build tools
FROM python:3.14-slim

# Install system dependencies required by the Digilent Adept 2 Runtime.
# The Runtime itself is proprietary, so it is NOT bundled — users add it
# via a derived Dockerfile (see comment below).
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       libusb-1.0-0 \
    && rm -rf /var/lib/apt/lists/*

# Copy the pinned virtual environment from the builder stage. `dwf-mcp-server`
# resolves to /app/.venv/bin/dwf-mcp-server via PATH.
COPY --from=builder /app/.venv /app/.venv
ENV PATH="/app/.venv/bin:$PATH"

# Digilent Adept 2 Runtime and WaveForms SDK (libdwf.so) are proprietary
# and NOT included in this image.
#
# Users should create a derived image that installs them from .deb packages
# downloaded with a web browser (files.digilent.com rejects non-browser
# clients). See README.md "Installation" for the Dockerfile, which pins the
# versions with ADEPT_VERSION / WAVEFORMS_VERSION build args and stubs
# xdg-* and udevadm for the packages' post-install scripts.

LABEL io.modelcontextprotocol.server.name="io.github.KenosInc/dwf-mcp-server"

CMD ["dwf-mcp-server"]
