#!/usr/bin/env bash
# Born-green check: generate an app per framework and run its own quality gate. The apps
# are checked at the same time; JOBS limits how many (default: 2).
#
#   task test                      every framework
#   task test FRAMEWORK=echo       just one
#   task test DB=mongo             on another database
#   task test GO_VERSION=1.26      on another Go version
#   task test OBSERVABILITY=simple     with the simple observability setup
#   task test OBSERVABILITY_ENGINE=datadog   with Datadog instead of the Grafana stack
#   task test AUTH=true AUTHORIZATION=true   with login and permissions
#   task test DB=postgres,clickhouse   with several databases
#   task test DB_MIGRATION=atlas       with Atlas migrations instead of goose
set -euo pipefail

TEMPLATE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
read -r -a frameworks <<<"${FRAMEWORK:-gin echo chi fiber}"

# The apps checked at the same time share the cores instead of competing for all of them.
jobs="${JOBS:-2}"
cores=$(($(getconf _NPROCESSORS_ONLN) / jobs))
export GOFLAGS="${GOFLAGS:-} -p=$((cores > 0 ? cores : 1))"

workdir="$(mktemp -d "${TMPDIR:-/tmp}/template-test.XXXXXX")"
trap 'rm -rf "$workdir"' EXIT

check() {
  local framework="$1"
  APP="demo-$framework" FRAMEWORK="$framework" OUTPUT="$workdir" TEMPLATE=local \
    "$TEMPLATE_DIR/scripts/create-app.sh"
  # The generator's variables (OWNER, DB_NAME...) are also settings of the generated
  # app, so they must not leak into its test run.
  cd "$workdir/demo-$framework"
  env -u APP -u FRAMEWORK -u MODULE -u GO_VERSION -u GIT_REPO -u DB -u DB_NAME -u DB_MIGRATION \
    -u AUTH -u AUTH_ENGINE -u AUTHORIZATION -u AUTHORIZATION_ENGINE \
    -u INFRA -u INFRA_ENGINE -u GITOPS -u GITOPS_ENGINE \
    -u CONTAINER -u OWNER -u OBSERVABILITY -u OBSERVABILITY_ENGINE -u OUTPUT -u DEST \
    -u DESCRIPTION -u SETUP -u TEMPLATE task check:all
}

failed=()
for ((i = 0; i < ${#frameworks[@]}; i += jobs)); do
  batch=("${frameworks[@]:i:jobs}")
  pids=()
  for framework in "${batch[@]}"; do
    (check "$framework") >"$workdir/$framework.log" 2>&1 &
    pids+=($!)
  done
  for j in "${!batch[@]}"; do
    status=0
    wait "${pids[$j]}" || status=$?
    echo "================ ${batch[$j]} ================"
    cat "$workdir/${batch[$j]}.log"
    [ "$status" = 0 ] || failed+=("${batch[$j]}")
  done
done
[ "${#failed[@]}" = 0 ] || { echo "The quality gate failed for: ${failed[*]}" >&2; exit 1; }
echo "All generated projects pass their quality gate: ${frameworks[*]}"
