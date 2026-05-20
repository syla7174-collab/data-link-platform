# Kintai domain example

This is a sanitized version of the original attendance integration domain.

The example demonstrates a practical data-link flow:

```text
sanitized Skysea-like operation log
  -> company attendance punch CSV
  -> local archive
```

Run it from the repository root:

```powershell
pwsh -File .\platform\scheduler\Invoke-Pipeline.ps1 `
  -PipelinePath .\domains\kintai\pipeline.json
```

The transform keeps the original business idea:

- Ignore rows without an employee ID.
- Convert start operation to punch type `1`.
- Convert end operation to punch type `2`.
- Group by employee and date.
- Use the earliest start time and latest end time.
- Do not synthesize missing punches.

All sample employee IDs and timestamps are fictitious.
