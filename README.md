# Personal Data Link Platform

A lightweight, scriptable data link platform for local files, CSV, HTTP APIs,
and future enterprise/cloud connectors such as SharePoint, Azure Blob, and S3.

This repository started as a practical internal integration tool. The open
source direction is to keep the useful parts: simple scripts, clear data
folders, run IDs, logs, archive/reject handling, and predictable pipelines.

## Current shape

- `tooling/` declares and checks local tools such as PowerShell.
- `platform/` contains the reusable runner and core helpers.
- `connectors/` contains source/target integrations.
- `transforms/` contains reusable transformation helpers.
- `pipelines/examples/` contains runnable sample pipelines.
- `domains/kintai/` is a sanitized attendance integration example.

## Quick start

Check local tooling first:

```powershell
pwsh -File .\tooling\bootstrap.ps1
```

Run the local CSV example:

```powershell
pwsh -File .\platform\scheduler\Invoke-Pipeline.ps1 `
  -PipelinePath .\pipelines\examples\local-csv-to-local-csv\pipeline.json
```

Expected output:

- Run logs under `logs/YYYY-MM-DD/`
- Structured run state under `.runs/<RunId>/run-state.json`
- Copied raw input under `pipelines/examples/local-csv-to-local-csv/work/raw/`
- Transformed output under `pipelines/examples/local-csv-to-local-csv/output/`
- Archived output under `pipelines/examples/local-csv-to-local-csv/archive/`

## Project goals

- Keep deployment small and local-first.
- Keep scripts readable and auditable.
- Make connectors pluggable.
- Treat logs, run IDs, archive, and reject folders as first-class behavior.
- Avoid hiding business rules inside a large black-box runtime.

See `docs/vision.md` and `docs/architecture.md` for the V0.1 direction.

## Examples

- `pipelines/examples/local-csv-to-local-csv/`: minimal CSV extract, transform,
  and archive pipeline.
- `domains/kintai/`: sanitized attendance data-link example based on the
  original business scenario.
