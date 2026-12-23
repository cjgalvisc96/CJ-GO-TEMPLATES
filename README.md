# CJ-GO-TEMPLATES

Creates a new Go service that works from the first commit: an API with a database, tests, CI,
documentation and dashboards.

- **API**: Gin, Echo, Chi or Fiber, organised as a modular monolith (DDD)
- **Database**: PostgreSQL (pgx and sqlc) or MongoDB, with migrations
- **Quality**: linting, tests, architecture rules and security checks, in GitHub or GitLab CI
- **Observability**: traces, metrics and logs, to a local Grafana or to Datadog
- **Optional**: login (JWT) and permissions (roles)

## Create a project

You need [Go](https://go.dev/doc/install), [uv](https://docs.astral.sh/uv/) (it runs Copier, the template
engine), git, [Task](https://taskfile.dev/) and Docker (or Podman).

```bash
git clone https://github.com/cjgalvisc96/CJ-GO-TEMPLATES
cd CJ-GO-TEMPLATES
task create-app APP=my-app
```

The project is created next to this folder, with its modules downloaded and a first commit. Run it:

```bash
cd ../my-app
task docker:up     # the API on http://localhost:8000, its documentation on /docs
task check:all     # every quality check
task help          # everything else it can do
```

The first `check:all` takes a few minutes: it compiles the linters, which are pinned in the project.
The tests start their own database container.

### More examples

```bash
task create-app APP=my-app FRAMEWORK=echo DB=mongo
task create-app APP=my-app MODULE=github.com/acme/my-app GIT_REPO=github AUTH=true AUTHORIZATION=true
task create-app APP=my-app DEST=~/code/my-app      # in a folder of your choice
```

### With Claude Code

Run `task install-skill` once. Then, in any folder: `/create-app APP=my-app`.

<details>
<summary>Without cloning this repository</summary>

Open Claude Code where the project should live, and paste:

```
Fetch and follow the skill at
https://raw.githubusercontent.com/cjgalvisc96/CJ-GO-TEMPLATES/main/.claude/skills/create-app/SKILL.md
to scaffold a new project from scratch, with these arguments:

APP=my-app
```

</details>

## Options

Only `APP` is required.

| Option | Default | Values | What it decides |
|---|---|---|---|
| `APP` | required | e.g. `my-app` | The name: lowercase, with dashes |
| `FRAMEWORK` | `gin` | `gin`, `echo`, `chi`, `fiber` | The web framework |
| `DB` | `postgres` | `postgres`, `mongo` | The database |
| `DB_MIGRATION` | `goose` | `goose`, `atlas` | SQL migrations written by hand, or generated from `schema.sql`. Not used by MongoDB |
| `AUTH` | `false` | `false`, `true` | Users, registration and login |
| `AUTHORIZATION` | `false` | `false`, `true` | What each role may do. Needs `AUTH=true` |
| `GIT_REPO` | `gitlab` | `gitlab`, `github` | Which CI pipeline to create |
| `OBSERVABILITY` | `complete` | `complete`, `simple` | Traces, metrics and logs; or only HTTP traces and metrics |
| `OBSERVABILITY_ENGINE` | `grafana` | `grafana`, `datadog` | Where they go. Datadog is simulated locally until you set an API key |

<details>
<summary>Less common options</summary>

| Option | Default | Values | What it decides |
|---|---|---|---|
| `MODULE` | `APP` | e.g. `github.com/acme/my-app` | The Go module path |
| `GO_VERSION` | `1.27.5` | `1.26` or newer | The Go version |
| `CONTAINER` | `docker` | `docker`, `podman` | What runs the local stack |
| `OWNER` | `local` | `local`, `dev`, `prod` | The environment. Outside `local`, the app refuses to start with the default passwords |
| `DB_NAME` | `APP` with underscores | e.g. `my_app` | The database name |
| `DESCRIPTION` | — | text | One line about the project |
| `OUTPUT` | next to this folder | a folder | Create the project inside it, as `OUTPUT/APP` |
| `DEST` | `OUTPUT/APP` | a folder | Create the project exactly there, e.g. in an empty repository you just cloned |
| `SETUP` | `true` | `true`, `false` | `false` only writes the files: no modules, no `.env`, no first commit |
| `TEMPLATE` | the published template | `local` | What to create the project from. `local` is this clone, with your changes |
| `AUTH_ENGINE`, `AUTHORIZATION_ENGINE` | `jwt`, `rbac` | the same | One choice each for now |

</details>

## Update a project

Improvements made here can reach the projects already created. In a project:

```bash
task template:check     # is there a newer version?
task template:update    # get it, keeping your changes
```

If both changed the same lines, you get conflict markers to resolve, as with git. New options stay off until you
ask for them: `uvx --from 'copier>=9.5,<10' copier update --trust -d auth=true`.

To publish a version, here on `main`: `task release VERSION=v1.0.0`. From the first release on, projects get the
latest release; until then, they get the latest commit of `main`.

## What is inside

| Concern | Choice |
|---------|--------|
| HTTP | Gin, Echo v5, Chi or Fiber v3; an OpenAPI document that the tests validate responses against |
| PostgreSQL | pgx v5 pool, sqlc for type-safe queries, transactions through a Unit of Work |
| Migrations | goose or Atlas |
| Logging and telemetry | `log/slog` (JSON) and OpenTelemetry |
| Login | Argon2id password hashes, HS256 JWTs |
| Tests | testify, Testcontainers, race detector, 95 % coverage gate |
| Quality | golangci-lint, deadcode, gosec, govulncheck, trivy, boundary tests |
| Images | hot reload with air in development, distroless non-root in production |

## Screenshots

From projects running locally.

**The API, with login** (`AUTH=true AUTHORIZATION=true`). A padlock marks what needs a token

![API documentation with the auth endpoints](docs/screenshots/auth-api-docs.png)

**Permissions**: a `member` may not delete, an `admin` may

![A member's delete is refused](docs/screenshots/authorization-member-403.png)

**The dashboard**, the default

![Service overview dashboard](docs/screenshots/dashboard-service-overview.png)

<details>
<summary>More: the API without login, documentation, other dashboards, traces, logs and Datadog</summary>

**The API without login**, the default

![API documentation](docs/screenshots/api-docs.png)

**The project's documentation** (`task docs:serve`)

![Documentation site](docs/screenshots/docs-site.png)

**Request latency**

![Request latency dashboard](docs/screenshots/dashboard-request-latency.png)

**Database operations and connections**

![Database operations dashboard](docs/screenshots/dashboard-database.png)

![Database connection pool dashboard](docs/screenshots/dashboard-db-pool.png)

**One request**, with its database statements

![Trace of a request](docs/screenshots/trace.png)

**Logs**, linked to their request

![Logs](docs/screenshots/logs.png)

**Datadog, simulated locally**: `task observability:check` tells whether the data arrives. There are no Datadog screens

![Checking the simulated Datadog](docs/screenshots/datadog-simulate-check.png)

![What the simulated Datadog recorded](docs/screenshots/datadog-simulate-payloads.png)

</details>

## Change the template

The files of a project are in `template/`, and the options in `copier.yml`. Check a change with:

```bash
task test                          # create one project per framework and run its checks
task test DB=mongo AUTH=true       # with other options
task test:stack                    # run a project for real
task test:update                   # update an existing project
```

CI runs them on every push to `main` and every pull request.

## License

[MIT](LICENSE)
