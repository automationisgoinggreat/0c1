---
id: OCI-1
title: 'helm-charts 01: A first generic chart goes through the pipeline'
status: needs-human
assignee: []
created_date: '2027-01-01T12:13:59Z'
updated_date: '2027-01-01T12:14:01Z'
field_updated_at:
  content: '2027-01-01T12:14:01.187Z'
labels: []
milestone: m-0
dependencies: []
documentation:
  - docs/plans/helm-charts/spec.md
type: task
ordinal: 1000
workflow_history:
  - at: '2027-01-01T12:14:01Z'
    status: needs-human
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
One generic Helm chart in `charts/<name>/` is linted, tested, scanned and
released by `make` targets, and `make rehearse` releases it to the throwaway
registry. Images keep working as they do. The open points in the
[spec](../../plans/helm-charts/spec.md) are settled with the owner first, starting with the chart.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 The chart is in scope: generic, and not for one application of ours
- [ ] #2 Lint, test, scan and release run locally by `make`, and no script or workflow names the chart
- [ ] #3 A chart that fails its tests or its scan writes no tag
- [ ] #4 A change to one chart releases that chart only, and no image
- [ ] #5 A chart and an image of the same name do not collide in the registry
- [ ] #6 After a rehearsal, Helm can pull the chart from the local registry by version and by digest
- [ ] #7 The README says how to verify and use a chart; `AGENTS.md` says how to add one
<!-- AC:END -->

## Questions & answers

<!-- SECTION:QUESTIONS:BEGIN -->
### Q1

Asked 2027-01-01T12:14:01Z by @claude

> Which generic Helm chart should be published first? It must not belong to one application of ours. An agent then settles the spec's other open points with you.
<!-- SECTION:QUESTIONS:END -->
