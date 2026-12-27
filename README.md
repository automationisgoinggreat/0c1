# 0c1

0c1, read "OCI", builds and publishes the generic container images we use or
provide. Each folder under `images/` is one image.

It has two goals:

1. **One home for many custom images, none tied to a specific application.**
   Adding an image takes a folder, not a new repo or pipeline. An application
   of ours that ships as an image is not here: it stays in its own repo, with
   its own `Dockerfile`.
2. **Uniform CI with minimal coupling to a forge.** Every image is built,
   tested, scanned and published the same way, by `make` targets that run on
   any machine with Docker. The GitHub workflows only call those targets, so
   another forge would need new workflow files, not a new pipeline.

## Images

| Image | Path | What it is |
| --- | --- | --- |
| [nanobot](images/nanobot/) | `ghcr.io/automationisgoinggreat/nanobot` | the nanobot AI assistant, with Node.js, `gh` and `summarize` |
| [wordpress](images/wordpress/) | `ghcr.io/automationisgoinggreat/wordpress` | PHP-FPM on Alpine to run WordPress, with `wp-cli` |

## Using an image

Each release writes three tags: `<version>`, `<version>-<short commit>` and
`latest`. **A tag proves nothing.** Any branch of this repo can publish an
image and move any tag. Use an image by digest, and check first that the
digest was built from `main`:

```sh
image=ghcr.io/automationisgoinggreat/wordpress
digest=$(docker buildx imagetools inspect "$image:latest" --format '{{.Manifest.Digest}}')

gh attestation verify "oci://$image@$digest" \
  --repo automationisgoinggreat/0c1 \
  --signer-workflow automationisgoinggreat/0c1/.github/workflows/images.yml \
  --source-ref refs/heads/main
```

If that passes, use `$image@$digest`. If it fails, do not use the image.

## Working on an image

```sh
mise trust && mise install     # Trivy, actionlint, bats
make build NAME=nanobot
make test NAME=nanobot
make scan NAME=nanobot
```

This needs Docker with buildx, `jq` and `mise`; a release also needs `skopeo`.
`make` lists every target. [AGENTS.md](AGENTS.md) explains how a build runs,
how to add an image, and how a change is handed back.

## License

The files in this repo are under the [MIT License](LICENSE). The software
inside the images keeps its own licenses.
