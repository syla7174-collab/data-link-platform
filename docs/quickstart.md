# Quickstart

Run the sample pipeline from the repository root:

```powershell
pwsh -File .\tooling\bootstrap.ps1
```

```powershell
pwsh -File .\platform\scheduler\Invoke-Pipeline.ps1 `
  -PipelinePath .\pipelines\examples\local-csv-to-local-csv\pipeline.json
```

The sample pipeline:

1. Copies `input/employees.csv` into `work/raw`.
2. Transforms active employees into `output/active-employees.csv`.
3. Archives the output file into `archive`.

Each run also creates `.runs/<RunId>/run-state.json`, which is useful for
debugging and future automation.

Run the sanitized attendance example:

```powershell
pwsh -File .\platform\scheduler\Invoke-Pipeline.ps1 `
  -PipelinePath .\domains\kintai\pipeline.json
```

If `pwsh` is not available, use the bundled PowerShell runtime if one is present
in your local environment.
