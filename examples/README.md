# Examples

- `sample-log-event.json` — an example log payload matching the shape
  expected by `lambda/log_processor.py`.
- `put-record-example.sh` — sends `sample-log-event.json` into the
  deployed Kinesis stream using the AWS CLI. Run from the repo root
  after `terraform apply`:

  ```bash
  ./examples/put-record-example.sh ap-south-1
  ```

See [../docs/Deployment-Guide.md](../docs/Deployment-Guide.md#6-send-a-test-log-record)
for what to expect afterward.
