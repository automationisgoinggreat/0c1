# Plan: Helm charts beside the images

Its Tickets are in `docs/backlog/`, under the milestone `helm-charts`. Filed on
2026-12-27 as a possible extension. Nothing is built until there is a chart to
publish.

## Problem

A Helm chart is an OCI artifact too, and the registry that holds our images can
hold charts. The pipeline cannot publish one: it assumes a `Dockerfile`, an
image in the local Docker daemon, and a build per architecture.

## Shape

- A `charts/<name>/` folder per chart, beside `images/<name>/`.
- The same path as an image: only what changed is released, by `make` targets
  that run locally, with a thin workflow on top.
- The same scope: generic charts we use or provide. The chart of an application
  of ours stays in that application's repo.
- The same promise to a consumer: use a digest, and check first that it was
  built from `main`.

## What carries over, and what does not

Carries over: change detection, the registry and its login, the attestation,
the rehearsal registry.

| Step | Image | Chart |
| --- | --- | --- |
| Definition | `Dockerfile`, `build-config.json` | `Chart.yaml`, which has its own version |
| Build | `docker build`, per architecture | `helm package`, once |
| Test | runs the container | `helm lint`, rendered templates, perhaps an install on a test cluster |
| Scan | known vulnerabilities | insecure Kubernetes settings |
| Tags | version, version and commit, `latest` | the chart's version, which must be SemVer |
| Push | by digest, then the tags | `helm push` writes the tag at once |

## Open

- **Which chart comes first.** It decides what the tests and the scan need.
- **Tag last.** Whether another tool, such as `oras`, can push a chart by digest
  and tag it afterwards, in a form Helm accepts.
- **A moving version.** An image's version tag moves with each release. For a
  chart, decide whether a released version may ever change.
- **Paths.** A chart and an image can share a name, so charts need a path of
  their own, such as `ghcr.io/<owner>/charts/<name>`.
- **Shared code.** Which scripts take both kinds, and which are written twice.
