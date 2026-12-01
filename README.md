# ASTRID: Autoformalisation Suite for Theorem Representation, Interpretation and Derivation

ASTRID is a command-line benchmark runner, dataset validator and result analyser for evaluating large language models on
autoformalisation tasks in [Lean 4](https://lean-lang.org/).

It is designed for use with [PLUM](https://github.com/anson-ryea/plum) and any other dataset following the V1 package
format.

Curated datasets and their pinned Lean environments are supplied externally. ASTRID handles task validation, isolated
per-sample workspaces, OpenRouter model execution, compiler-feedback repair, tracing and offline scoring.

## Prerequisites

- **Java 17+** (to run `astrid.jar`).
- **Lean 4 & Lake** via [`elan`](https://github.com/leanprover/elan) matching the dataset's `lean-toolchain` (required
  for `run`, `resume`, reference validation and Lean integration tests; not needed for `analyse`).
- **OpenRouter API key** (`OPENROUTER_API_KEY`) for `run` and `resume`.

## Installation

### Download the JAR (recommended)

1. Download the latest `astrid.jar` from the [GitHub Releases](https://github.com/anson-ryea/astrid/releases) page.
2. Verify it works:

```sh
java -jar astrid.jar --version
java -jar astrid.jar --help
```

> [!NOTE]
> Run `astrid.jar` from a directory containing ASTRID's `prompts/` folder (e.g. a checkout of this repository or the
extracted release bundle).

### Build or run from source

```sh
git clone https://github.com/anson-ryea/astrid.git
cd astrid

# Run directly via the bundled Kotlin wrapper (macOS/Linux; use .\kotlin.bat on Windows)
./kotlin run -- --help

# Or package astrid.jar locally (requires a JDK with `jar`)
./scripts/dist.sh
```

### Credentials

Export `OPENROUTER_API_KEY` in your shell or place it in a `.env` file in the working directory:

```dotenv
OPENROUTER_API_KEY=sk-or-...

# Optional: Langfuse OpenTelemetry export
# LANGFUSE_HOST=https://cloud.langfuse.com
# LANGFUSE_PUBLIC_KEY=pk-lf-...
# LANGFUSE_SECRET_KEY=sk-lf-...
```

## Quick start

Before running Lean tasks against a dataset checkout, populate its Lake package cache in the dataset directory (for
example with `lake exe cache get` or `lake build`).

```sh
# 1. Validate a dataset checkout (no API calls)
java -jar astrid.jar validate ../plum
java -jar astrid.jar validate ../plum --check-references --paper-id paper_1

# 2. Run a benchmark (writes to runs/<run-id>/ by default)
java -jar astrid.jar run config/controlled-example.json ../plum my-run
java -jar astrid.jar run config/controlled-example.json ../plum my-subset \
  --paper-id paper_1 --task-type 2 --condition paper_evidence

# 3. Resume an interrupted run
java -jar astrid.jar resume my-run ../plum

# 4. Analyse saved runs (text, json or csv)
java -jar astrid.jar analyse runs/my-run
java -jar astrid.jar analyse runs/model-a runs/model-b --k 1 --k 5 --format json --output report.json
```

While the live dashboard is running, press `l` for logs, `i` for run info, `q` to stop and keep partial results, or
`Shift+Q` to stop and discard the run. Use `--ui plain` for append-only logs.

## Configuration

Run configurations follow [schemas/run-config-v1.schema.json](schemas/run-config-v1.schema.json) —
see [config/controlled-example.json](config/controlled-example.json) for a full template.

- `model.context_length` / `model.max_output_tokens`: set to `null` to resolve advertised maxima from OpenRouter.
- `max_workspace_tool_calls_per_attempt`: positive integer or `null` enables isolated file workspaces; `0` or omitted
  uses response mode.
- `limits`: optional `sample_timeout` (ISO-8601 duration) and `max_total_tokens_per_sample`.
- `pricing`: optional `input_usd_per_million` and `output_usd_per_million` for labelled cost estimates.

## Tests

```sh
# Quick synthetic suite (no Lean or API key needed)
./kotlin test --exclude-tag=lean-integration

# Native Lean integration suite (prepare build/test-lean first; see testResources/lean/README.md)
./kotlin test --include-tag=lean-integration
```
