#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

EXPECTED_CLUSTER="final-project-eks"
CURRENT_CONTEXT=$(kubectl config current-context)

if [[ "$CURRENT_CONTEXT" != *"$EXPECTED_CLUSTER"* ]]; then
  echo "ERROR: Kubernetes context does not match $EXPECTED_CLUSTER" >&2
  exit 1
fi

EXPECTED_AWS_ACCOUNT="322405785915"
CURRENT_AWS_ACCOUNT=$(aws sts get-caller-identity --query Account --output text)

if [[ "$CURRENT_AWS_ACCOUNT" != "$EXPECTED_AWS_ACCOUNT" ]]; then
  echo "ERROR: AWS account does not match the final project." >&2
  exit 1
fi

RDS_ENDPOINT=$(terraform output -raw db_endpoint)
RDS_SECRET_ARN=$(terraform output -raw db_secret_arn)

DJANGO_SECRET_KEY=$(sed -n 's/^DJANGO_SECRET_KEY=//p' Django/.env.production)

DB_PASSWORD=$(aws secretsmanager get-secret-value \
  --secret-id "$RDS_SECRET_ARN" \
  --query SecretString \
  --output text | python3 -c 'import json,sys; print(json.load(sys.stdin)["password"])')

kubectl create secret generic django-app-secret \
  --namespace default \
  --from-literal=POSTGRES_HOST="$RDS_ENDPOINT" \
  --from-literal=POSTGRES_PASSWORD="$DB_PASSWORD" \
  --from-literal=DJANGO_SECRET_KEY="$DJANGO_SECRET_KEY" \
  --dry-run=client -o yaml | kubectl apply --server-side -f -

unset DB_PASSWORD DJANGO_SECRET_KEY

echo "Django Kubernetes Secret configured."
