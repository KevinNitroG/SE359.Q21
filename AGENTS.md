Use the mcp (prioritize to use mcp server)

Or cli (curl,..) when the mcp doesn't have commands that we need, or the mcp connection is lost.

host: http://localhost:8080
user: admin
password: admin
token if need: 111e00cf671516f10e22a9efaf5dc1e389

## MCP

If mcp connection lost:

- it may be limited by timeout of the connection.
  In this case, tell the user to restart the mcp client

## Validate

Use the following command to validate Jenkinsfile:

```bash
curl -X POST -u "admin:111e00cf671516f10e22a9efaf5dc1e389" \
  -F "jenkinsfile=<Jenkinsfile" \
  "http://localhost:8080/pipeline-model-converter/validate"
```
