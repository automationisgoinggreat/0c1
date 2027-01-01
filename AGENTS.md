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
   - Generic Helm charts may join the images later. That is a
     [Plan](docs/plans/helm-charts/spec.md), not a feature: build nothing for
     it ahead of its Ticket, and avoid choices that would rule it out.
2. **Uniform CI with minimal coupling to a specific forge.** Every image takes
   the same path, and that path runs without a forge.
   - Work is done by a `make` target that also runs locally. A workflow file
     holds only what the forge must do: triggers, the job matrix, runners,
     login, passing files between jobs, the attestation.
   - Keep forge names, variables and APIs out of `bin/`, the `Makefile` and
     the image folders. Pass such a value in from the workflow.
   - Before using a forge feature or a marketplace action, check whether a
     target can do it.

What is tied to GitHub today: the files in `.github/`, and the attestation
with the `gh` command that verifies it. `make matrix` and `make tagged-digest`
print the `key=value` lines GitHub takes as job outputs. Do not add to this
list without a reason.

## Layout

```text
README.md                         what is published, and how to verify a digest
images/<name>/Dockerfile          one folder per image; the folder is the build context
images/<name>/build-config.json   version, architectures, build args
images/<name>/Makefile            optional: the image's own `test` target
images/<name>/.trivyignore.yaml   optional: scan findings accepted for now
images/<name>/README.md           how to run the image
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

- `lint` checks the scripts, the workflows, the Tickets and the image folders.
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
make lint                         # shellcheck, actionlint, every image folder, the Tickets
make changed BASE=<commit>        # the image folders changed since a commit
make shell-preflight              # shfmt, shellcheck and the bats tests
```

- The targets call `trivy`, `actionlint` and `bats` from `PATH`. In a shell
  that mise does not activate, put `mise exec --` in front of `make`.
- Not from mise, and needed on the machine: Docker with buildx, `jq`,
  `shellcheck` (lint), `shfmt` (`shell-preflight`), `skopeo` (rehearsal) and
  GNU `parallel` (the wordpress tests).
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

## Changing an image

1. Read `images/<name>/AGENTS.md`, if there is one.
2. Make the change in the image's folder.
3. Raise `version` in `build-config.json` when a consumer should notice the
   change: other software versions, settings or behaviour. A change to tests
   or docs needs no new version. Every change in the folder is released on
   merge either way.
4. Run `make build`, `make test` and `make scan` with `NAME=<name>`, then
   `make lint`.
5. If the scan fails, fix it, in this order: a newer base image or package, a
   newer version of the software, a forced newer dependency with a check that
   the software still works. Only a finding that none of these can fix goes
   into `.trivyignore.yaml`, and the hand-back says so.
6. Update the image's `README.md` if what a user sees has changed.
7. Commit, run `make rehearse BASE=main`, and hand the change back as below.
   The rehearsal releases what is committed, not what is in the working tree.

## Adding an image

First check that it belongs here (goal 1). A generic image is a runtime, a
tool, or someone else's software that we package. An application of ours that
ships as an image stays in its own repo and brings its own `Dockerfile`; it
may build on an image from here.

1. Create `images/<name>/Dockerfile`, with any files it copies next to it.
   Name the base image by a tag that states its version, such as
   `8.5-fpm-alpine`: never `latest`, and not a digest, which would keep
   security fixes out until someone changes it.
2. Write its `build-config.json`. Put versions that change there as build
   args, not in the `Dockerfile`.
3. Write its `README.md`: what it is, how to run it, its settings.
4. Add it to the table in the root `README.md`.
5. Continue with step 4 of "Changing an image".
6. Say in the hand-back what the owner must do once, by hand, on the package's
   settings page after its first release:
   - Make the package public. GitHub creates it private, and until then nobody
     can pull or verify it. This cannot be undone.
   - Under "Manage Actions access", lower this repo's role from Admin to
     Write. With Admin, a workflow on any branch can delete the package. No
     release has run with Write yet: if one fails to push, set it back to
     Admin and correct this step.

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
  cannot sign as `main`. The command is in the [README](README.md); without
  its `--source-ref` it accepts an image from any branch.

Neither helps against a deleted package. GitHub gives this repo the Admin role
on each package it publishes, and with it any branch can delete the package.
"Adding an image" says how to lower the role.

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
  registry, and starting or re-running a workflow. `make rehearse` is allowed:
  its registry is a throwaway one on this machine.

## Agent skills

### Issue tracker

Tickets are in `docs/backlog/`, worked on with the `backlog` command. Plans
are `docs/plans/<slug>/spec.md`. See `docs/agents/issue-tracker.md`. Our rules
win over the tool's own guide (`backlog agent-instructions`). Above all, an
agent stops at `in-review` and never sets `done`.

### Triage labels

See `docs/agents/triage-labels.md`.
