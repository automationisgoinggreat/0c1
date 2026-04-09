ARG BASE_IMAGE_TAG=python3.12-bookworm-slim
FROM ghcr.io/astral-sh/uv:${BASE_IMAGE_TAG}

ARG NANOBOT_AI_VERSION

# Install Node.js 20 for the WhatsApp bridge
RUN apt-get update && \
  apt-get install -y --no-install-recommends curl ca-certificates gnupg git openssh-client wget tmux && \
  mkdir -p /etc/apt/keyrings && \
  curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg && \
  echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_20.x nodistro main" > /etc/apt/sources.list.d/nodesource.list && \
  apt-get update && \
  out=$(mktemp) && \
  wget -nv -O$out https://cli.github.com/packages/githubcli-archive-keyring.gpg && \
  cat $out | tee /etc/apt/keyrings/githubcli-archive-keyring.gpg > /dev/null && \
  chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg && \
  mkdir -p -m 755 /etc/apt/sources.list.d && \
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | tee /etc/apt/sources.list.d/github-cli.list > /dev/null && \
  apt-get install -y --no-install-recommends nodejs gh && \
  apt-get purge -y gnupg && \
  apt-get autoremove -y && \
  rm -rf /var/lib/apt/lists/*
RUN npm i -g @steipete/summarize
RUN uv tool install nanobot-ai[discord]@${NANOBOT_AI_VERSION} --with pynacl --with davey
# WORKDIR /app
#
# # Install Python dependencies first (cached layer)
# COPY pyproject.toml README.md LICENSE ./
# RUN mkdir -p nanobot bridge && touch nanobot/__init__.py && \
#     uv pip install --system --no-cache . && \
#     rm -rf nanobot bridge
#
# # Copy the full source and install
# COPY nanobot/ nanobot/
# COPY bridge/ bridge/
# RUN uv pip install --system --no-cache .
#
# # Build the WhatsApp bridge
# RUN git config --global url."https://github.com/".insteadOf "ssh://git@github.com/"
#
# WORKDIR /app/bridge
# RUN npm install && npm run build
# WORKDIR /app

# Create config directory
RUN mkdir -p /root/.nanobot

# Gateway default port
EXPOSE 18790

ENTRYPOINT ["nanobot"]
CMD ["gateway"]
