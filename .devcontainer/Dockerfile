FROM mcr.microsoft.com/devcontainers/python:3.12-bookworm

RUN apt-get update && apt-get install -y --no-install-recommends \
        usbutils \
    && rm -rf /var/lib/apt/lists/*

# Install the Digilent Adept 2 Runtime and WaveForms SDK (libdwf.so) when
# their .deb packages are present in .devcontainer/debs/ (gitignored).
# files.digilent.com rejects non-browser clients, so download them with a web
# browser, e.g. digilent.adept.runtime_2.30.4_amd64.deb and
# digilent.waveforms_3.25.1_amd64.deb. Without them (as in CI) the container
# builds without the SDK. The build context is bind-mounted only for this step,
# so the .deb files never end up in an image layer. The post-install scripts
# call desktop and udev tools that do not exist in a container: stub them so
# `dpkg --configure` can finish.
RUN --mount=type=bind,source=.,target=/tmp/ctx \
    if ls /tmp/ctx/debs/digilent.adept.runtime_*.deb /tmp/ctx/debs/digilent.waveforms_*.deb > /dev/null 2>&1; then \
      apt-get update \
      && (apt-get install -y --no-install-recommends \
            /tmp/ctx/debs/digilent.adept.runtime_*.deb /tmp/ctx/debs/digilent.waveforms_*.deb || true) \
      && for cmd in xdg-desktop-menu xdg-icon-resource xdg-mime udevadm; do \
           printf '#!/bin/sh\nexit 0\n' > "/usr/bin/$cmd" && chmod +x "/usr/bin/$cmd"; \
         done \
      && dpkg --configure -a \
      && dpkg -s digilent.adept.runtime digilent.waveforms > /dev/null \
      && rm -rf /var/lib/apt/lists/*; \
    else \
      echo "Digilent .deb packages not found in .devcontainer/debs/: building without the SDK"; \
    fi

# Allow vscode user to access USB devices (owned by root:root in the container)
RUN usermod -aG root vscode

# Install uv (fast Python package manager)
RUN pip install --no-cache-dir uv

# Make mise-installed tools available to all shells. mise itself is installed
# in post-create.sh; the shims directory is harmless to add to PATH before
# the tools land — entries in a missing directory are simply ignored.
ENV PATH="/home/vscode/.local/share/mise/shims:/home/vscode/.local/bin:${PATH}"

# Smoke tests: fail the build early if any image-level tool is missing.
# yamllint and the rest of the lint toolchain (rumdl, taplo, shellcheck)
# are installed at post-create time via mise, not here.
RUN python3 --version \
    && uv --version
