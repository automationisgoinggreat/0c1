# nanobot

[nanobot](https://github.com/HKUDS/nanobot), a personal AI assistant, with the
tools it calls: Node.js and `npm` for the WhatsApp bridge, `git`, `gh`, `uv`,
`tmux` and `summarize`. Built for amd64.

Everything nanobot keeps is in `/root/.nanobot`, so give it a volume. `$IMAGE`
is the image by digest, see [the repo's README](../../README.md#using-an-image).

```sh
docker volume create nanobot

# Once: write the default config and workspace.
docker run --rm -v nanobot:/root/.nanobot "$IMAGE" onboard

# Add a provider's API key, and the channels you want, to config.json.
docker run --rm -it -v nanobot:/root/.nanobot --entrypoint bash "$IMAGE"

# Run the gateway. It refuses to start without an API key.
docker run -d --name nanobot -v nanobot:/root/.nanobot "$IMAGE"
```

- The command is `nanobot gateway` by default. Any other subcommand works the
  same way, such as `docker run ... "$IMAGE" status`.
- The gateway listens on port 18790. Publish it only if something outside the
  container needs it.
- `config.json` holds secrets, so treat the volume as one.
- It runs as root in the container.
