# Architecture

The V0.1 architecture has six layers.

```text
tooling
  Declares and checks local tools such as PowerShell.

platform/scheduler
  Runs a pipeline JSON file step by step.

platform/core
  Provides path resolution, JSON loading, run context, logging, and file state.

connectors
  Extract and load scripts for concrete systems such as local files or HTTP APIs.

transforms
  Reusable helpers and pipeline-specific transform scripts.

pipelines
  JSON definitions that compose connectors and transforms into runnable flows.
```

## Tooling layer

The platform is PowerShell-first, so the local PowerShell runtime is an explicit
dependency rather than an accidental folder in the repository.

`tooling/tool-manifest.json` declares required tools. `tooling/bootstrap.ps1`
checks the local machine and reports whether the required tools are available.

Runtime binaries and local caches should stay outside committed source folders,
usually under `.tools/` or an ignored compatibility folder such as `00_Env/`.

## Pipeline model

A pipeline is a JSON file with a `name` and ordered `steps`.

Supported step types in the first runner:

- `extract`: calls `connectors/<connector>/Extract.ps1`
- `transform`: calls a script referenced by the step
- `load`: calls `connectors/<connector>/Load.ps1`

Every step receives:

- `Step`: the step configuration object.
- `Context`: run metadata, including `RunId`, `ProjectRoot`, `PipelineDir`,
  `PipelineName`, `LogPath`, `RunDir`, and `StatePath`.

## Run state

Each pipeline run writes a structured state file:

```text
.runs/<RunId>/run-state.json
```

The state file records:

- Pipeline status: `running`, `succeeded`, or `failed`.
- Start and finish timestamps.
- Log path.
- Each step's name, type, connector/script, status, timestamps, error, and
  rejected files.

This is the foundation for retry, UI, notifications, and audit trails.

## Reject handling

A step may define a `reject` path:

```json
{
  "name": "transform-active-employees",
  "type": "transform",
  "input": "work/raw/employees.csv",
  "output": "output/active-employees.csv",
  "reject": "reject"
}
```

When that step fails, the runner moves files from the step `input` path into:

```text
<reject>/<RunId>/<StepName>/
```

The reject folder also receives `reject-reason.json`, which records the run ID,
pipeline name, step name, timestamp, and error message.

Reject handling only moves `input` files for steps that explicitly configure a
`reject` path. It does not move an extract step's `source` files by default.

## Data folders

The recommended file lifecycle is:

```text
raw -> stage -> out -> archive
                 -> reject
```

Pipelines may keep these folders inside the pipeline example directory or use
top-level shared folders, depending on the deployment style.
