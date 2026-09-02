# httpget-helpers

A small collection of bash helpers around `curl` for scheduled jobs. Every
request prints one row with status code, total time, connect time and body
size, and the exit code tells cron whether the call succeeded.

## Quick start

```sh
git clone https://github.com/jotteplott/httpget-helpers
cd httpget-helpers
./bin/httpget -u https://api.internal/health -t 5 -r 2 -o out
```

```text
api.internal/health                       200    0.184s    0.041s     512
```

## Flags

| Flag | Default | Meaning |
| --- | --- | --- |
| `-u`, `--url` | none | Request URL, must start with `http://` or `https://`. |
| `-m`, `--method` | `GET` | HTTP method handed to curl. |
| `-H`, `--header` | none | Extra header, repeatable. |
| `-o`, `--out-dir` | `.` | Directory that receives the response body. |
| `-t`, `--timeout` | `10` | Per-request timeout in seconds. |
| `-r`, `--retries` | `0` | Retries curl performs on transient failures. |
| `-c`, `--config` | none | JSON file with defaults. |
| `-b`, `--body` | off | Echo the response body to stdout. |
| `-q`, `--quiet` | off | Drop the stderr note about the body file. |

## Configuration

`-c` reads a flat JSON object; command line flags override file values and
unknown keys are rejected rather than ignored.

```json
{
  "timeout": 10,
  "retries": 2,
  "output_dir": "out",
  "headers": ["Accept: application/json"]
}
```

## Exit codes

| Code | Meaning |
| --- | --- |
| `0` | Response status below 400. |
| `1` | Response status 400 or above. |
| `2` | Bad arguments, unreadable config or unknown config key. |
| `3` | Transport error or missing tool. |

## Cron usage

```sh
*/5 * * * * /opt/httpget/bin/httpget -c /etc/httpget.json -u https://api.internal/health -q >> /var/log/httpget.log 2>&1
```

The status row goes to stdout and warnings to stderr, so one redirect keeps
the history while cron still sees the exit code.

## Tests

```sh
./tests/run_tests.sh
```

The suite stubs `curl` on `PATH`; nothing touches the network.

## Caveats

Bodies are written by URL basename and are never pruned. Point `-o` at a
directory that some other job cleans up, or keep only the metrics.
