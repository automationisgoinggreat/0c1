# 0c1

0c1, read "OCI", builds and publishes the generic container images we use or
provide. Each folder under `images/` is one image.

It has two goals:

1. **One home for many custom images, none tied to a specific application.**
   Adding an image takes a folder, not a new repo or pipeline. An application
   of ours that ships as an image is not here: it stays in its own repo, with
   its own `Dockerfile`. Generic Helm charts, which are OCI artifacts too, may
   [follow later](docs/plans/helm-charts/spec.md).
2. **Uniform CI with minimal coupling to a forge.** Every image is built,
   tested, scanned and published the same way, by `make` targets that run on
   any machine with Docker. The GitHub workflows only call those targets, so
   another forge would need new workflow files, not a new pipeline.

## Images

| Image | Path | Built for | What it is |
| --- | --- | --- | --- |
| [wordpress](images/wordpress/) | `ghcr.io/automationisgoinggreat/wordpress` | amd64, arm64 | PHP-FPM on Alpine to run WordPress, with `wp-cli` |

Each image's own page says how to run it.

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

Do not leave out `--source-ref`. It is the only part that tells `main` from
another branch: without it, an image published from any branch passes too.

## Working on an image

You need Docker with buildx, `jq` and [mise](https://mise.jdx.dev), which
installs Trivy, actionlint and bats at the pinned versions. `make lint` also
needs `shellcheck`, a rehearsal `skopeo`, and the WordPress tests GNU
`parallel`.

```sh
mise trust && mise install               # once per checkout
make build NAME=wordpress
make test NAME=wordpress
mise exec -- make scan NAME=wordpress
```

`mise exec --` puts the pinned tools on the `PATH`. Leave it out if your shell
activates mise. `make` lists every target. [AGENTS.md](AGENTS.md) explains how a build runs,
how to add an image, and how a change is handed back.

## License

The files in this repo are under the [MIT License](LICENSE). The software
inside the images keeps its own licenses.
