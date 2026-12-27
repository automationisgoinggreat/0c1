ARG BASE_IMAGE_TAG=python3.12-bookworm-slim
FROM ghcr.io/astral-sh/uv:${BASE_IMAGE_TAG}

ARG NANOBOT_AI_VERSION

# Node.js runs the WhatsApp bridge, which nanobot builds with npm at run time,
# and summarize, whose current releases need Node.js 24. The upgrade picks up
# Debian fixes that are newer than the base image.
RUN apt-get update && \
  apt-get upgrade -y && \
  apt-get install -y --no-install-recommends curl ca-certificates gnupg git openssh-client wget tmux && \
  mkdir -p /etc/apt/keyrings && \
  curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg && \
  echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_24.x nodistro main" > /etc/apt/sources.list.d/nodesource.list && \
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
# nanobot-ai 0.1.5 asks for dulwich<1.0.0, and every such release has known HIGH
# vulnerabilities. Drop the override once nanobot-ai allows a fixed one.
RUN echo 'dulwich>=1.2.9,<2' > /tmp/overrides.txt && \
  uv tool install nanobot-ai[discord]@${NANOBOT_AI_VERSION} --with pynacl --with davey \
    --overrides /tmp/overrides.txt && \
  rm /tmp/overrides.txt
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
