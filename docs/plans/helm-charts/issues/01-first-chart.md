# 01 — A first generic chart goes through the pipeline

Status: needs-info — which chart comes first
Blocked by: none
Type: task

## What to build

One generic Helm chart in `charts/<name>/` is linted, tested, scanned and
released by `make` targets, and `make rehearse` releases it to the throwaway
registry. Images keep working as they do. The open points in the
[spec](../spec.md) are settled with the owner first, starting with the chart.

## Acceptance criteria

- [ ] The chart is in scope: generic, and not for one application of ours
- [ ] Lint, test, scan and release run locally by `make`, and no script or workflow names the chart
- [ ] A chart that fails its tests or its scan writes no tag
- [ ] A change to one chart releases that chart only, and no image
- [ ] A chart and an image of the same name do not collide in the registry
- [ ] After a rehearsal, Helm can pull the chart from the local registry by version and by digest
- [ ] The README says how to verify and use a chart; `AGENTS.md` says how to add one

## Comments
