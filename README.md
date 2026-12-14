# WorkOrder Modernization Lab

**A fictional work-order portal, rebuilt from Classic ASP in ASP.NET Core 10.**
One finished system that shows the whole modernization story: read the legacy
app, rebuild it safely in modern .NET, and run it on AWS.

> **Demo:** run it locally below — no AWS account needed for the demo.
> **3-minute walkthrough:** see [`docs/demo-script.md`](docs/demo-script.md).

## The legacy problem

Most small manufacturers still run a work-order system that looks like
[`legacy/workorders_list.asp`](legacy/workorders_list.asp): inline SQL built by
string concatenation, the `sa` password in source code, plain-text passwords,
session-based login, no tests, no audit trail. It works — until it doesn't,
and nobody can tell who changed what.

This repo is the "after" picture for the same screens, plus the migration
notes that explain every change: [`docs/migration-notes.md`](docs/migration-notes.md).

## Architecture

```
Browser ──► ASP.NET Core 10 (Razor Pages + minimal APIs)
               │  EF Core
               ▼
            SQL Server (Docker locally / RDS when deployed)
               │
               ├─► Cognito — JWT validation, Admin / Technician roles
               ├─► S3 — presigned upload URLs (browser uploads direct)
               └─► Lambda file worker — validates type/size, marks Ready/Rejected
```

- **Stack:** .NET 10 / ASP.NET Core 10, C#, EF Core 10, Razor Pages, xUnit, Docker, GitHub Actions
- **AWS:** Cognito, S3, Lambda (`dotnet10` managed runtime), API Gateway (upload-URL endpoint), CloudWatch
- **Decisions:** [`docs/adr/`](docs/adr/) — Razor Pages over a SPA, Cognito over
  home-grown auth, presigned URLs, async Lambda file processing, EF Core/SQL Server

## Run it locally (under 10 minutes)

Prerequisites: [.NET 10 SDK](https://dotnet.microsoft.com/download/dotnet/10.0).

```bash
git clone https://github.com/aarongore/Asp-to-.net-lab-1.git
cd Asp-to-.net-lab-1
dotnet run --project src/WorkOrders.Web
```

Open http://localhost:5000 (or the URL shown), click **Demo Login**, and sign in
as **Demo Admin** or **Demo Technician**. Seeded fictional data is already there:
3 customers, 5 work orders (2 overdue), and an audit trail.

No Docker or AWS account is needed for the demo — the app uses an in-memory
database and a demo sign-in when Cognito is not configured.

### With SQL Server (Docker)

```bash
docker compose up -d db
# then set the connection string and run the app:
ConnectionStrings__WorkOrders="Server=localhost,1433;Database=WorkOrders;User Id=sa;Password=YourStrong!Passw0rd;TrustServerCertificate=True" \
  dotnet run --project src/WorkOrders.Web
```

## Tests and CI

```bash
dotnet test
```

GitHub Actions (`.github/workflows/ci.yml`) builds the solution and runs the
xUnit tests on every push and pull request. Tests cover the status workflow
(invalid transitions rejected), authorization rules, overdue logic, attachment
validation, the presigned-URL shape, and the Lambda worker's Ready/Rejected
marking.

### .NET 10 upgrade verification (December 14, 2026)

Upgraded from .NET 8 to the supported .NET 10 LTS release (all projects target
`net10.0`; EF Core / JwtBearer 10.0.16; Lambda worker on the `dotnet10`
runtime). Verified locally with .NET SDK 10.0.405:

- `dotnet build WorkOrders.sln -c Release` — succeeded, **0 errors, 0 warnings**
- All **34 xUnit test cases passed** (workflow, overdue, authorization,
  attachment validation, seed data, presigned URL, Lambda worker)
- Web smoke test: demo login as Admin and Technician loads, and the signed-in
  portal renders on ASP.NET Core 10

## Demo cost guardrails

| Item | Cost when idle | Guardrail |
|---|---|---|
| App (local demo) | $0 | No cloud resources at all |
| S3 attachments bucket | ~$0 | Lifecycle rule expiring demo files (see below); private bucket |
| Lambda file worker | $0 idle | 256 MB, 30 s timeout, per-invocation billing |
| Cognito user pool | $0 under 50k MAU | — |
| RDS (when deployed) | Smallest instance, or shut down between demos | AWS Budget alarm set **before** deploying anything |

**Before deploying to AWS:** set an AWS Budget alarm, use the smallest database
option, expire demo uploads in S3, and never commit keys. No secrets live in
this repo — AWS and Cognito values come from environment variables only.

To deploy for real you still need to: create the Cognito user pool with
Admin/Technician groups, create the private S3 attachments bucket with a
lifecycle rule, deploy the Lambda worker with an S3 trigger, and point the app
at the connection string. The app reads all of that from `appsettings.json` /
environment variables — see the `Aws` and `Cognito` sections.

## What I would do next with a real client

Phased strangler-fig rollout (details in `docs/migration-notes.md`): run the
new app beside the legacy one, move one workflow at a time, cut over writes,
then decommission. Parked ideas live in [`docs/backlog.md`](docs/backlog.md).

## Layout

```
src/WorkOrders.Web/           Razor Pages + minimal APIs
src/WorkOrders.Core/          Domain rules, workflow, interfaces
src/WorkOrders.Infrastructure/ EF Core, S3 presigned URLs, Cognito helpers
src/WorkOrders.FileWorker/    Lambda file-processing function
tests/WorkOrders.Tests/       xUnit tests
legacy/                       Synthetic Classic ASP / VBScript samples
docs/                         ADRs, migration notes, demo script, backlog
```

All data in this repo is fictional and invented for the demo. Nothing was
copied from a former employer.
