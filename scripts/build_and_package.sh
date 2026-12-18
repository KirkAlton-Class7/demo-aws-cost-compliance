#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PYTHON_DIR="$ROOT_DIR/lambdas/auto_remediate_required_tags"
NODE_DIR="$ROOT_DIR/lambdas/nat_cost_reporter"

# Build in fresh directories so stale dependencies and old ZIP entries stay out.
STAGE="$(mktemp -d "${TMPDIR:-/tmp}/cost-compliance.XXXXXXXX")"
trap 'rm -rf -- "$STAGE"' EXIT
mkdir "$STAGE/python" "$STAGE/node"

python3 -m pip install --no-compile -r "$PYTHON_DIR/requirements.txt" -t "$STAGE/python"
cp "$PYTHON_DIR/main.py" "$STAGE/python/"
(
  cd "$STAGE/python"
  zip -qr ../auto_remediate_required_tags.zip .
)

cp "$NODE_DIR"/{package.json,package-lock.json,index.ts,tsconfig.json} "$STAGE/node/"
(
  cd "$STAGE/node"
  npm ci --include=dev --ignore-scripts --no-audit --no-fund
  npm run build --ignore-scripts
  npm prune --omit=dev --ignore-scripts --no-audit --no-fund
  zip -qr ../nat_cost_reporter.zip dist node_modules -x 'node_modules/.package-lock.json'
)

mv "$STAGE/auto_remediate_required_tags.zip" "$PYTHON_DIR/"
mv "$STAGE/nat_cost_reporter.zip" "$NODE_DIR/"

echo "Artifacts packaged:
 - lambdas/auto_remediate_required_tags/auto_remediate_required_tags.zip
 - lambdas/nat_cost_reporter/nat_cost_reporter.zip"
