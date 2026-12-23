---
name: create-app
description: >-
  Scaffold a new modular-monolith Go service (Gin, Echo, Chi or Fiber) from the
  CJ-GO-TEMPLATES Copier template, into a new directory or a freshly created repository. Use when
  the user asks to create, generate, scaffold or bootstrap a new app/service/project from the
  template, e.g. `/create-app APP=my-app` or `/create-app APP=my-app FRAMEWORK=echo`.
argument-hint: APP=<name> [FRAMEWORK=gin|echo|chi|fiber] [MODULE=<module path>] [GO_VERSION=1.27.5] [GIT_REPO=github|gitlab] [DB=postgres|aurora|mongo|clickhouse|oracle|sqlserver, or several: postgres,clickhouse] [DB_NAME=<name>] [DB_MIGRATION=goose|atlas] [AUTH=true|false] [AUTHORIZATION=true|false] [INFRA=true|false] [INFRA_ENGINE=terragrunt|opentofu] [GITOPS=true|false] [CONTAINER=docker|podman] [OWNER=local|dev|prod] [OBSERVABILITY=simple|complete] [OBSERVABILITY_ENGINE=grafana|datadog] [DEST=<dir>] [DESCRIPTION="<text>"] [SETUP=false]
---

# Skill: Create an App

Scaffold a new application from the published template
`gh:cjgalvisc96/CJ-GO-TEMPLATES`. This skill is self-contained: it works from any directory and
any repository, with no checkout of the template. It needs `go`, `uv` (to run Copier) and
`git`.

Arguments: `$ARGUMENTS`

## Arguments

| Variable | Meaning |
|----------|---------|
| `APP` | Application name in kebab-case (`my-app`). **Required.** |
| `FRAMEWORK` | `gin`, `echo`, `chi` or `fiber`. Default: `gin`. |
| `MODULE` | Go module path, e.g. `github.com/acme/my-app`. Default: `APP`. |
| `GO_VERSION` | Go version, `1.26` or newer, as `1.x` or `1.x.y`. Default: `1.27.5`. |
| `GIT_REPO` | `github` or `gitlab`: which CI pipeline is generated. Default: `gitlab`. |
| `DB` | `postgres`, `aurora`, `mongo`, `clickhouse`, `oracle` or `sqlserver`; or several separated by commas, the main one first. Default: `postgres`. |
| `DB_NAME` | Database name (lowercase letters, digits, underscores). Default: `APP` with underscores. |
| `DB_MIGRATION` | Migration tool for PostgreSQL: `goose` (hand-written SQL) or `atlas` (SQL generated from `schema.sql`, Atlas Community edition). Default: `goose`. Ignored by MongoDB. |
| `AUTH`, `AUTH_ENGINE` | `true` or `false`: users and login; the engine is `jwt`. Default: `false`. |
| `AUTHORIZATION`, `AUTHORIZATION_ENGINE` | `true` or `false`: what each user may do; the engine is `rbac`. Needs `AUTH=true`. Default: `false`. |
| `INFRA`, `INFRA_ENGINE` | `true` or `false`: AWS infrastructure in `infra/`; the engine is `terragrunt` or `opentofu`. Default: `false`, `terragrunt`. |
| `GITOPS`, `GITOPS_ENGINE` | `true` or `false`: Kubernetes manifests in `gitops/`; the engine is `argo`. Default: `false`. |
| `CONTAINER` | `docker` or `podman`: engine used by the local stack. Default: `docker`. |
| `OWNER` | Environment: `local`, `dev` or `prod`. Default: `local`. |
| `OBSERVABILITY` | `simple` (HTTP traces and metrics, one dashboard) or `complete` (adds database spans, logs, a `/metrics` endpoint and more dashboards). Default: `complete`. |
| `OBSERVABILITY_ENGINE` | Where telemetry goes: `grafana` (local Tempo, Prometheus, Loki and Grafana) or `datadog` (collector forwards to Datadog, needs `DD_API_KEY` in `.env`). Default: `grafana`. |
| `DEST` | Project directory. Default: see step 2. |
| `DESCRIPTION` | One-line project description. |
| `SETUP=false` | Only render the files (skip `go mod tidy`, `.env`, `git init` and the first commit). |

## Steps

### 1. Resolve the arguments

- If `APP` is missing, ask the user for it. If `FRAMEWORK` is missing, use `gin`.
- If the request was phrased in prose ("create an echo app called billing-api"), translate it
  into the variables above.
- `APP` must match `^[a-z][a-z0-9]*(-[a-z0-9]+)*$`. If the user gave something else
  (`My App`, `my_app`), propose the kebab-case form and confirm before continuing.

### 2. Choose the destination

If `DEST` was given, use it. Otherwise look at the current directory:

- **A blank repository** — it holds nothing but `.git`, a `README*`, a `LICENSE*` and/or a
  `.gitignore` (a fresh clone of a newly created repo): scaffold **into it** (`DEST=.`). The
  template replaces `README.md` and `.gitignore`.
- **Not inside a git repository**: scaffold into `./<APP>`.
- **Inside a repository that already has content**: do not assume. Ask whether the project should
  go in a sibling directory (`../<APP>`), a subdirectory (`./<APP>`), or elsewhere.

Never write into a directory that already holds other files, and never delete anything to make
room — report it and ask for another destination.

### 3. Generate

```bash
uvx --from 'copier>=9.5,<10' copier copy --trust --defaults --overwrite \
  -d app_name=<APP> -d framework=<FRAMEWORK> \
  gh:cjgalvisc96/CJ-GO-TEMPLATES <DEST>
```

- Add `-d go_version=<GO_VERSION>` when one was given (otherwise the template's default, 1.27.5,
  applies). Versions below 1.26 are rejected: the code uses its standard library.
- Add `-d module_path=<MODULE>` when one was given. If the destination is a clone with an `origin`
  remote and no `MODULE` was given, suggest the path of that remote (`github.com/<owner>/<repo>`).
- Add `-d git_repo=<GIT_REPO>` when one was given. `gitlab` (the default) generates
  `.gitlab-ci.yml`; `github` generates `.github/workflows/ci.yml` instead. If the destination is
  a clone whose `origin` remote is on GitHub and no `GIT_REPO` was given, suggest `github`.
- Add `-d db=<DB>`, `-d db_name=<DB_NAME>`, `-d container=<CONTAINER>`, `-d owner=<OWNER>` and
  `-d observability=<OBSERVABILITY>` when given (lowercase). Likewise
  `-d observability_engine=<OBSERVABILITY_ENGINE>`, `-d db_migration=<DB_MIGRATION>`, `-d auth=…`,
  `-d auth_engine=…`, `-d authorization=…`, `-d authorization_engine=…`, `-d infra=…`, `-d infra_engine=…`,
  `-d gitops=…` and `-d gitops_engine=…`.
- For several databases, the first one is `-d db=<first>` and the others are a list:
  `-d 'extra_dbs=[clickhouse, mongo]'`.
- Only these frameworks and databases exist: for any other, say so and stop.
- Add `-d description="<DESCRIPTION>"` when one was given.
- Prefix the command with `SETUP=false ` when the user asked for files only.
- `--trust` is required: the template's post-render tasks run `go mod tidy`, seed `.env`, and — only when the destination is not already inside a git
  repository — run `git init` and create the first commit.

In an existing repository nothing is committed: leave the new files for the user to review and
commit, and do not commit or push unless asked.

### 4. Verify

Unless `SETUP=false` was given, confirm the project is born green:

```bash
cd <DEST> && task check:all
```

The integration tests start a throwaway database container, so the container engine must be
running. If it is unavailable, run the checks that need none (`task check:linter check:build
check:deadcode check:sast check:architecture` and `task test:unit`) and say that the integration tests were not
run. The first run compiles the pinned tools and takes a few minutes.

This runs golangci-lint, the compiler, deadcode, gosec, sqlc (PostgreSQL), the tests with the coverage
gate, and the architecture tests (it needs [Task](https://taskfile.dev/); if `task` is missing, say so instead of
improvising the commands). If it fails, show the failing output and stop: a red gate on a freshly
generated project is a template bug to report, not something to patch in the new project.

### 5. Report

Tell the user where the project is, whether a first commit was created or the files are waiting
to be committed, and the next commands:

```bash
task <CONTAINER>:up      # database and API on http://localhost:8000 (docker:up or podman:up)
task <CONTAINER>:smoke
task docs:serve          # the project's documentation
task                     # every task
```

Mention that `dummy` is an example bounded context to copy, rename or delete, that the project
carries its own agent harness (`.harness/`, linked from `.claude/`) with rules, skills
(`add-bounded-context`, `add-use-case`) and specialists (`architect`, `tester`), and that
`task template:update` brings later template versions into it. With `INFRA` or `GITOPS`, point to
`docs/deployment.md`, whose first steps (accounts, approvals) only a person can do. With `OWNER=dev` or `prod`, add that
`DB_PASSWORD` (and `JWT_SECRET` with `AUTH=true`) in `.env` must be changed first: the app refuses to
start on the default ones.
