# 0c1: container images, built and published from one repo

"0c1" reads "OCI". Each folder under `images/` is one container image. A
GitHub Actions workflow builds the folders a change touches and publishes
them to GitHub's container registry.

## Layout

```text
images/<name>/Dockerfile          one folder per image; the folder is the build context
images/<name>/build-config.json   optional: build args and a tag prefix
.github/workflows/build-images.yml
bin/                              local helpers
Makefile, include/default.mk      make targets
```

## How a build runs

- The workflow runs on a push to `main` and on a pull request against
  `main`, when the change touches `images/**`.
- Its first job lists the image folders that changed. When it cannot see
  the commit to compare with (a first push, a force-push), it lists every
  folder.
- Each listed image is built in its own job. `build-config.json` supplies
  `build_args` (a list of `KEY=value`) and `tag_prefix`.
- A push to `main` publishes `ghcr.io/<owner>/0c1/<name>`, tagged
  `<tag_prefix>sha-<short commit>` and `<tag_prefix>main`. A pull request
  builds and publishes nothing.
- The workflow logs in to the registry with the repository secret
  `GHCR_TOKEN`.
- Nothing tests or scans an image, and it is built for one architecture.

## Commands

```sh
make                              # help: lists the targets
make shell-preflight              # shfmt, shellcheck, and bats if tests/ exists
bin/1nf-build-image images/<name> # build one image locally
```

- `bin/1nf-build-image` tags its result `<name>:<tag_prefix>latest` in the
  local Docker daemon. That is not a tag the workflow publishes.
- `make list-all-image-tags` does not work: it reads a file and calls a
  script that are not in this repo.
- `.envrc` loads a `.env` if one exists. `.env` is ignored by git; keep
  secrets out of every tracked file.

## Adding an image

1. Create `images/<name>/Dockerfile`, with any files it copies next to it.
2. Pin the base image. Put versions that change in `build-config.json` as
   build args, not in the `Dockerfile`.
3. Build it locally, then hand the change back as below.

## Handing work back

An agent's work ends as a branch cut from `main`, pushed, with a pull
request against `main`. An agent that cannot push to the remote hands back
a local commit on that branch and says so. The owner merges. An agent never
pushes `main` or a tag, never force-pushes a branch it did not create, and
never merges.

A push to `main` publishes images, so merging is also releasing.

## Lanes

A Lane is one agent's own git worktree and branch of this repo; the human
keeps the main checkout and merges what a Lane hands back. Lanes branch
from `main`.

- Multi-runtime: nothing here runs as a service, so any number of Lanes can
  work at once. No port or path on the machine is fixed.
- One name is shared per account: a local build tags `<name>:<tag_prefix>latest`
  in the account's Docker daemon, whichever checkout ran it. Two Lanes that
  build the same image overwrite each other's tag; the last build wins.
- There is no `lane-setup` or `lane-teardown`, and a Lane gets no files
  from the main checkout.
- Never from a Lane, unless a human says so: pushing an image to a
  registry, and starting or re-running a workflow.

## Agent skills

### Issue tracker

Plans and their Tickets live in `docs/plans/<slug>/` (spec + `issues/NN-*.md`);
this repo has no Backlog yet. See `docs/agents/issue-tracker.md`.

### Triage labels

The five default roles, written as the ticket's `Status:` line. See
`docs/agents/triage-labels.md`.
