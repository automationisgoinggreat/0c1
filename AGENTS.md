# 0c1: container images, built and published from one repo

"0c1" reads "OCI". Each folder under `images/` is one container image. A
GitHub Actions workflow builds the folders a change touches and publishes
them to GitHub's container registry.

## Layout

```text
images/<name>/Dockerfile          one folder per image; the folder is the build context
images/<name>/build-config.json   version, architectures, build args
images/<name>/Makefile            optional: the image's own `test` target
images/<name>/.trivyignore.yaml   optional: scan findings accepted for now
images/<name>/AGENTS.md           optional: what to know before changing that image
.github/workflows/build-images.yml
bin/                              the scripts behind the make targets
tests/                            bats tests of those scripts
Makefile, include/default.mk      make targets
mise.toml                         pinned Trivy and actionlint
```

## How a build runs

- The workflow runs on a push to `main` and on a pull request against
  `main`, when the change touches `images/**`.
- Its first job lists the image folders that changed. When it cannot see
  the commit to compare with (a first push, a force-push), it lists every
  folder.
- Each listed image is built in its own job, with the `build_args` of its
  `build-config.json`.
- A push to `main` publishes `ghcr.io/<owner>/0c1/<name>`, tagged
  `sha-<short commit>` and `main`. A pull request builds and publishes
  nothing.
- The workflow logs in to the registry with the repository secret
  `GHCR_TOKEN`.
- The workflow does not call the make targets below yet, so on GitHub
  nothing tests or scans an image, and it is built for one architecture.

## What an image folder declares

`build-config.json` is required:

```json
{ "version": "1.2.3", "architectures": ["amd64"], "build_args": ["KEY=value"] }
```

- `version` is the image's tag. Raise it when the image's content changes in
  a way a consumer should notice.
- `architectures` lists `amd64`, `arm64` or both. A build for another one
  is refused.
- `build_args` is optional.

A folder with tests has a `Makefile` with a `test` target. The root target
calls it with `IMAGE=<name>:<version>`, the image that `make build` made.

A finding that has no usable fix goes into the folder's `.trivyignore.yaml`
by CVE and path, with the reason and an `expired_at` date.

## Commands

```sh
make                              # help: lists the targets
mise trust && mise install        # once per checkout: Trivy and actionlint
make build NAME=<name>            # build one image locally
make test NAME=<name>             # its own tests; says so when it has none
make scan NAME=<name>             # fails on a fixable CRITICAL or HIGH finding
make rehearse BASE=<commit>       # release what changed since a commit, locally
make lint                         # shellcheck, actionlint, every image folder
make changed BASE=<commit>        # the image folders changed since a commit
make shell-preflight              # shfmt, shellcheck and the bats tests
```

- The targets call `trivy` and `actionlint` from `PATH`. In a shell that
  mise does not activate, use `mise exec -- make scan NAME=<name>`.
- `make build` tags its result `<name>:<version>` in the local Docker
  daemon. That is not a tag the workflow publishes.
- `.envrc` loads a `.env` if one exists. `.env` is ignored by git; keep
  secrets out of every tracked file.

## Releasing

`make release NAME=<name> REGISTRY=<registry>` builds, tests, scans and
pushes, and stops at the first failure. `make push` has two steps that also
run alone:

- `push-digest` pushes the image that `make build` left in the daemon, for
  one architecture and without a tag. It never builds again, so the tested
  image is the published one. It leaves the digest in `.digests/`.
- `push-tags` writes `<version>`, `<version>-<short commit>` and `latest` in
  one call, all naming one digest. It refuses while a declared architecture
  has no digest for this commit.

Both refuse an image folder with uncommitted changes. They need `skopeo`
and Docker's `buildx`.

`make rehearse` does all this against a throwaway registry on this machine,
for the images that differ from `BASE`, and removes the registry afterwards.
It does not cover arm64, a tag that answers for two architectures, the
login with `GITHUB_TOKEN`, or the build attestation. Those first run on
GitHub.

## Adding an image

1. Create `images/<name>/Dockerfile`, with any files it copies next to it.
2. Write its `build-config.json`. Pin the base image. Put versions that
   change there as build args, not in the `Dockerfile`.
3. Build, test, scan and lint it locally, then hand the change back as below.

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
- One name is shared per account: a local build tags `<name>:<version>`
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
