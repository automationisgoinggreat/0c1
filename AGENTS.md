# 0c1: container images, built and published from one repo

"0c1" reads "OCI". Each folder under `images/` is one container image. A
GitHub Actions workflow builds the folders a change touches and publishes
them to GitHub's container registry.

## Goals

Judge every change against these two:

1. **Many custom images, without specific applications.** The repo is for
   generic images we use or provide. Adding one must stay cheap: a folder, and
   no change to the pipeline.
   - What is specific to an image lives in its folder. No script, target or
     workflow names an image.
   - An image that needs something new from the pipeline gets it as an option
     any folder can declare, not as a special case.
2. **Uniform CI with minimal coupling to a specific forge.** Every image takes
   the same path, and that path runs without a forge.
   - Work is done by a `make` target that also runs locally. A workflow file
     holds only what the forge must do: triggers, the job matrix, runners,
     login, passing files between jobs, the attestation.
   - Keep forge names, variables and APIs out of `bin/`, the `Makefile` and
     the image folders. Pass such a value in from the workflow.
   - Before using a forge feature or a marketplace action, check whether a
     target can do it.

What is tied to GitHub today: the files in `.github/`, the attestation and the
`gh` command that verifies it, and `bin/build-image`, which reads
`GITHUB_REPOSITORY` to label an image with its source. `make matrix` and
`make tagged-digest` print the `key=value` lines GitHub takes as job outputs.
Do not add to this list without a reason.

## Layout

```text
README.md                         what is published, and how to verify a digest
images/<name>/Dockerfile          one folder per image; the folder is the build context
images/<name>/build-config.json   version, architectures, build args
images/<name>/Makefile            optional: the image's own `test` target
images/<name>/.trivyignore.yaml   optional: scan findings accepted for now
images/<name>/AGENTS.md           optional: what to know before changing that image
.github/workflows/                build and release; weekly scan of what is published
bin/                              the scripts behind the make targets
tests/                            bats tests of those scripts
Makefile, include/default.mk      make targets
mise.toml                         pinned Trivy, actionlint and bats
```

## How a build runs

`.github/workflows/images.yml` runs on every pull request against `main` and
every push to `main`. Its steps call the make targets below, so what it does
can be run locally.

- `lint` checks the scripts, the workflows and the image folders.
- `changes` lists the image folders that changed. When it cannot see the
  commit to compare with (a first push, a force-push), it lists every folder.
- `build` builds, tests and scans each of them, once per declared
  architecture, on a native runner. On a push to `main` it then pushes the
  image by digest.
- `tags` runs on a push to `main` only, and only if every `build` leg passed:
  one failing image holds back the tags of all images in that push. It writes
  `ghcr.io/<owner>/<name>` with the tags `<version>`,
  `<version>-<short commit>` and `latest`, and attaches a build attestation.

The only credential is the job's own `GITHUB_TOKEN`. Every action is named by
a full commit id.

`.github/workflows/scan-published.yml` scans `latest` of every image once a
week, for a CVE that appears after a release.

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
mise trust && mise install        # once per checkout: Trivy, actionlint, bats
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

First check that it belongs here (goal 1). A generic image is a runtime, a
tool, or someone else's software that we package. An application of ours that
ships as an image stays in its own repo and brings its own `Dockerfile`; it
may build on an image from here.

1. Create `images/<name>/Dockerfile`, with any files it copies next to it.
2. Write its `build-config.json`. Pin the base image. Put versions that
   change there as build args, not in the `Dockerfile`.
3. Add it to the table in the `README.md`.
4. Build, test, scan and lint it locally, then hand the change back as below.

## Handing work back

An agent's work ends as a branch cut from `main`, pushed, with a pull
request against `main`. An agent that cannot push to the remote hands back
a local commit on that branch and says so. The owner merges. An agent never
pushes `main` or a tag, never force-pushes a branch it did not create, and
never merges.

A push to `main` publishes images, so merging is also releasing.

### Guarded paths

A change to one of these changes how every image is built or how agents
work. Keep it in a pull request of its own where possible, and name it in the
description, so that the owner reads it line by line:

- `.github/`
- `Makefile`, `include/`, `bin/` and `mise.toml`
- every agent doc: `AGENTS.md` and `CLAUDE.md` in any folder, and
  `docs/agents/`

## Who can publish, and what a consumer must check

Any branch can publish. Whoever can push a branch can change its workflow,
let it ask for `packages: write`, and push any image or move any tag, `latest`
included. Nothing on GitHub prevents that here.

This is accepted. The registry takes the workflow's own token or a classic
personal token. A personal token would be a long-lived secret in the repo, and
the workflow's own token cannot be limited to `main`. So the protection sits
with the consumer:

- **A tag proves nothing.** Production names an image by digest, so a moved
  tag changes nothing there.
- **A digest is checked before it is used.** Each release from `main` carries
  a signed attestation of the repo, the workflow and the branch. A branch
  cannot sign as `main`. The command is in the [README](README.md).

The repo holds no secret, and must not get one: every branch could read it.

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
