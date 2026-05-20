# Vision

Personal Data Link Platform is a small integration runtime for people who need
to connect practical data sources without operating a large ETL product.

The platform should work well for:

- Local files, CSV, Excel exports, and folders shared by business users.
- Internal HTTP APIs.
- SharePoint document libraries.
- Azure Blob Storage and AWS S3.
- Small database loads and extracts.
- Workflows that need logs, run IDs, archive, and reject handling.

## Non-goals for V0.1

- No web UI.
- No distributed scheduler.
- No heavy database-backed metadata store.
- No attempt to replace Airbyte, n8n, or Azure Data Factory.

## Product stance

The platform is scriptable rather than no-code. A technical user should be able
to read a pipeline, understand each step, and debug failures from files and logs.
