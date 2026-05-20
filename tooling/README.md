# Tooling

This layer describes and checks the local tools needed to run the platform.

The source repository should not commit large runtime binaries. Local tool
caches belong in ignored folders such as:

```text
.tools/
00_Env/
```

Run the bootstrap check from the repository root:

```powershell
pwsh -File .\tooling\bootstrap.ps1
```

The check currently requires PowerShell 7.4 or newer. It looks for:

- `pwsh` on `PATH`
- `.tools/powershell/pwsh.exe`
- `00_Env/Installers/7/pwsh.exe` as a legacy local fallback

Use JSON output when another script needs to consume the result:

```powershell
pwsh -File .\tooling\bootstrap.ps1 -AsJson
```
