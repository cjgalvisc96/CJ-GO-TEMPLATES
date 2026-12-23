#!/usr/bin/env bash
# Scaffold a new application from this template. Driven by environment variables,
# which `task create-app` fills from its Task variables:
#
#   task create-app APP=my-app [FRAMEWORK=gin|echo|chi|fiber]
#
# Optional: GO_VERSION=<1.x[.y]>  MODULE=<module path>  GIT_REPO=github|gitlab  DB=<database>
#           DB_MIGRATION=goose|atlas  AUTH=true|false  AUTHORIZATION=true|false
#           CONTAINER=docker|podman  OWNER=local|dev|prod  OBSERVABILITY=simple|complete
#           OBSERVABILITY_ENGINE=grafana|datadog
#           OUTPUT=<parent dir> | DEST=<project dir>
#           DESCRIPTION=<text>  SETUP=false  TEMPLATE=<copier source>
set -euo pipefail

TEMPLATE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMPLATE_URL="gh:cjgalvisc96/CJ-GO-TEMPLATES"
FRAMEWORKS="gin echo chi fiber"
COPIER="${COPIER:-uvx --from copier>=9.5,<10 copier}"

app="${APP:-}"
framework="${FRAMEWORK:-gin}"
description="${DESCRIPTION:-}"
go_version="${GO_VERSION:-}"
module="${MODULE:-}"
git_repo="${GIT_REPO:-}"
db="$(printf '%s' "${DB:-}" | tr '[:upper:]' '[:lower:]')"
container="$(printf '%s' "${CONTAINER:-}" | tr '[:upper:]' '[:lower:]')"
owner="$(printf '%s' "${OWNER:-}" | tr '[:upper:]' '[:lower:]')"
observability="$(printf '%s' "${OBSERVABILITY:-}" | tr '[:upper:]' '[:lower:]')"
observability_engine="$(printf '%s' "${OBSERVABILITY_ENGINE:-}" | tr '[:upper:]' '[:lower:]')"
db_name="${DB_NAME:-}"
db_migration="$(printf '%s' "${DB_MIGRATION:-}" | tr '[:upper:]' '[:lower:]')"
auth="$(printf '%s' "${AUTH:-}" | tr '[:upper:]' '[:lower:]')"
auth_engine="$(printf '%s' "${AUTH_ENGINE:-}" | tr '[:upper:]' '[:lower:]')"
authorization="$(printf '%s' "${AUTHORIZATION:-}" | tr '[:upper:]' '[:lower:]')"
authorization_engine="$(printf '%s' "${AUTHORIZATION_ENGINE:-}" | tr '[:upper:]' '[:lower:]')"
# The published template by default; TEMPLATE=local renders this checkout as it
# is on disk (uncommitted changes included).
template="${TEMPLATE:-$TEMPLATE_URL}"
export SETUP="${SETUP:-true}"

usage() {
  cat <<USAGE
Usage: task create-app APP=<name> [FRAMEWORK=<framework>] [MODULE=<path>] [GO_VERSION=<version>]
                       [GIT_REPO=github|gitlab] [DB=postgres|mongo] [DB_NAME=<name>]
                       [DB_MIGRATION=goose|atlas] [AUTH=true|false] [AUTHORIZATION=true|false]
                       [CONTAINER=docker|podman] [OWNER=local|dev|prod]
                       [OBSERVABILITY=simple|complete] [OBSERVABILITY_ENGINE=grafana|datadog]
                       [OUTPUT=<dir> | DEST=<dir>]
                       [DESCRIPTION=<text>] [SETUP=false] [TEMPLATE=local]

  APP             Application name in kebab-case, e.g. my-app (required)
  FRAMEWORK       ${FRAMEWORKS// / | } (default: gin)
  GO_VERSION      Go version, 1.26 or newer, as 1.x or 1.x.y (default: 1.27.5)
  MODULE          Go module path, e.g. github.com/acme/my-app (default: APP)
  GIT_REPO        github | gitlab: which CI pipeline to generate (default: gitlab)
  DB              postgres | mongo (default: postgres)
  DB_NAME         Database name (default: APP with underscores)
  DB_MIGRATION    goose | atlas: migration tool for PostgreSQL (default: goose)
  AUTH            true | false: users, registration and login (default: false)
  AUTH_ENGINE     jwt (default: jwt)
  AUTHORIZATION   true | false: what each user may do; needs AUTH=true (default: false)
  AUTHORIZATION_ENGINE  rbac (default: rbac)
  CONTAINER       docker | podman: engine used by the local stack (default: docker)
  OWNER           local | dev | prod: the environment (default: local)
  OBSERVABILITY   simple | complete: HTTP traces and metrics, or also database spans,
                  logs, /metrics and more dashboards (default: complete)
  OBSERVABILITY_ENGINE  grafana | datadog: where telemetry goes (default: grafana)
  OUTPUT          Parent directory; the project goes in OUTPUT/APP (default: next to this repo)
  DEST            Exact project directory instead, e.g. a freshly cloned empty repository
  DESCRIPTION     One-line project description
  SETUP=false     Only render the files: skip go mod tidy, .env, git init and the first commit
  TEMPLATE=local  Render this checkout (with uncommitted changes) instead of $TEMPLATE_URL
USAGE
}

die() { echo "create-app: $*" >&2; exit 1; }

[ $# -eq 0 ] || { usage >&2; die "arguments are not supported; pass variables, e.g. APP=my-app FRAMEWORK=echo"; }
[ -n "$app" ] || { usage >&2; die "APP is required"; }
[[ "$app" =~ ^[a-z][a-z0-9]*(-[a-z0-9]+)*$ ]] \
  || die "invalid app name '$app': use lowercase letters, digits and single dashes (e.g. my-app)"
case " $FRAMEWORKS " in
  *" $framework "*) ;;
  *) die "unknown framework '$framework' (choose one of: ${FRAMEWORKS// /, })" ;;
esac
[ -z "$go_version" ] || [[ "$go_version" =~ ^1\.(2[6-9]|[3-9][0-9])(\.[0-9]+)?$ ]] \
  || die "invalid GO_VERSION '$go_version': use 1.x or 1.x.y, 1.26 or newer (e.g. 1.27.5)"
case "$git_repo" in
  ""|github|gitlab) ;;
  *) die "unknown GIT_REPO '$git_repo' (choose one of: github, gitlab)" ;;
esac
case "$db" in
  ""|postgres|mongo) ;;
  postgresql) db=postgres ;;
  mongodb) db=mongo ;;
  *) die "unknown DB '$db' (choose one of: postgres, mongo)" ;;
esac
case "$db_migration" in
  ""|goose|atlas) ;;
  *) die "unknown DB_MIGRATION '$db_migration' (choose one of: goose, atlas)" ;;
esac
case "$auth" in
  ""|true|false) ;;
  *) die "unknown AUTH '$auth' (choose one of: true, false)" ;;
esac
case "$auth_engine" in
  ""|jwt) ;;
  *) die "unknown AUTH_ENGINE '$auth_engine' (choose one of: jwt)" ;;
esac
case "$authorization" in
  ""|true|false) ;;
  *) die "unknown AUTHORIZATION '$authorization' (choose one of: true, false)" ;;
esac
case "$authorization_engine" in
  ""|rbac) ;;
  *) die "unknown AUTHORIZATION_ENGINE '$authorization_engine' (choose one of: rbac)" ;;
esac
[ "$authorization" != true ] || [ "$auth" = true ] \
  || die "AUTHORIZATION=true needs AUTH=true: permissions belong to a user"
case "$owner" in
  ""|local|dev|prod) ;;
  *) die "unknown OWNER '$owner' (choose one of: local, dev, prod)" ;;
esac
case "$observability" in
  ""|simple|complete) ;;
  *) die "unknown OBSERVABILITY '$observability' (choose one of: simple, complete)" ;;
esac
case "$observability_engine" in
  ""|datadog|grafana) ;;
  *) die "unknown OBSERVABILITY_ENGINE '$observability_engine' (choose one of: grafana, datadog)" ;;
esac
case "$container" in
  ""|docker|podman) ;;
  *) die "unknown CONTAINER '$container' (choose one of: docker, podman)" ;;
esac
command -v uv >/dev/null 2>&1 \
  || die "uv is required (it runs Copier, the template engine): https://docs.astral.sh/uv/getting-started/installation/"
[ "$SETUP" = false ] || command -v go >/dev/null 2>&1 || die "Go is required: https://go.dev/doc/install"
[ -z "${DEST:-}" ] || [ -z "${OUTPUT:-}" ] || die "give OUTPUT or DEST, not both"

if [ -n "${DEST:-}" ]; then
  mkdir -p "$DEST"
  dest="$(cd "$DEST" && pwd)"
else
  output="${OUTPUT:-$(dirname "$TEMPLATE_DIR")}"
  mkdir -p "$output"
  dest="$(cd "$output" && pwd)/$app"
fi

# An existing destination is fine only if it is a blank repository: nothing but
# what a fresh clone holds. Those few files are replaced by the template's.
if [ -d "$dest" ]; then
  extra="$(find "$dest" -mindepth 1 -maxdepth 1 \
    ! -name .git ! -name .gitignore ! -iname 'README*' ! -iname 'LICENSE*' -print -quit)"
  [ -z "$extra" ] || die "destination is not empty: $dest (found $(basename "$extra"))"
fi

source_args=("$template")
if [ "$template" = local ]; then
  # --vcs-ref HEAD: render the checkout as it is, not its latest tag.
  source_args=(--vcs-ref HEAD "$TEMPLATE_DIR")
fi

answers=(-d "app_name=$app" -d "framework=$framework")
[ -z "$description" ] || answers+=(-d "description=$description")
[ -z "$go_version" ] || answers+=(-d "go_version=$go_version")
[ -z "$module" ] || answers+=(-d "module_path=$module")
[ -z "$git_repo" ] || answers+=(-d "git_repo=$git_repo")
[ -z "$db" ] || answers+=(-d "db=$db")
[ -z "$container" ] || answers+=(-d "container=$container")
[ -z "$owner" ] || answers+=(-d "owner=$owner")
[ -z "$observability" ] || answers+=(-d "observability=$observability")
[ -z "$observability_engine" ] || answers+=(-d "observability_engine=$observability_engine")
[ -z "$db_name" ] || answers+=(-d "db_name=$db_name")
[ -z "$db_migration" ] || answers+=(-d "db_migration=$db_migration")
[ -z "$auth" ] || answers+=(-d "auth=$auth")
[ -z "$auth_engine" ] || answers+=(-d "auth_engine=$auth_engine")
[ -z "$authorization" ] || answers+=(-d "authorization=$authorization")
[ -z "$authorization_engine" ] || answers+=(-d "authorization_engine=$authorization_engine")

echo "==> Rendering $app ($framework, Go ${go_version:-1.27.5}) into $dest"
# --trust: the template bootstraps the project (see _tasks in copier.yml).
$COPIER copy --trust --defaults --overwrite --quiet "${answers[@]}" "${source_args[@]}" "$dest"

echo
echo "Created $app ($framework) in $dest"
echo
echo "Next:"
echo "  cd $dest"
[ "$SETUP" != false ] || echo "  task env:create   # download the modules and seed .env"
echo "  task check:all    # lint, build, dead code, insecure code, tests + coverage, architecture"
case "$owner" in ""|local) ;; *) echo "  # set real secrets in .env: OWNER=$owner refuses the default ones" ;; esac
echo "  task ${container:-docker}:up    # the database and the API on http://localhost:8000"
echo "  task help"
