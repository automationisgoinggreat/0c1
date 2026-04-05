# 0c1 — OCI Image Collection

Monorepo of OCI images built from Dockerfiles via GitHub Actions and published to GitHub Container Registry (GHCR).

## Repository structure

```
images/<name>/Dockerfile   — one folder per image, each with its own Dockerfile
.github/workflows/         — CI/CD pipelines
```

## How builds work

- The workflow `.github/workflows/build-images.yml` triggers on pushes and PRs to `main` that touch `images/**`.
- A change-detection job diffs the commit to identify which `images/<name>` folders were modified.
- Each changed image is built in parallel via a matrix strategy.
- On push to `main`: images are built and pushed to `ghcr.io/<owner>/0c1/<image-name>`.
- On PRs: images are built but not pushed (validation only).
- Tags applied: `sha-<short>`, `main` (branch ref), `pr-<n>` (PR ref).

## Adding a new image

1. Create `images/<name>/Dockerfile`.
2. Add any supporting files (configs, scripts) in the same folder.
3. Push or open a PR — the workflow picks it up automatically.

## Conventions

- Image names match their folder name under `images/`.
- Each image folder is self-contained: the Docker build context is `images/<name>/`.
- Keep Dockerfiles minimal and pin base image tags for reproducibility.
- No secrets in Dockerfiles — use build args or runtime env vars where needed.
