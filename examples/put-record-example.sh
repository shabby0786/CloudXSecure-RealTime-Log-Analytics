#!/usr/bin/env bash
# Example: send a single test log record into the Kinesis stream.
# Run this after `terraform apply` from the repo root.
#
# Usage: ./examples/put-record-example.sh <environment-region e.g. ap-south-1>

set -euo pipefail
REGION="${1:-ap-south-1}"
STREAM_NAME="$(terraform output -raw kinesis_stream_name)"

aws kinesis put-record \
  --stream-name "${STREAM_NAME}" \
  --partition-key "example-$(date +%s)" \
  --data file://examples/sample-log-event.json \
  --region "${REGION}"

echo "Sent 1 record to Kinesis stream: ${STREAM_NAME}"
