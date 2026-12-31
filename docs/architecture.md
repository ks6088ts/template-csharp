# Architecture

How the pieces fit together. For the reasons, see [Decisions](decisions.md).

## Layers

```text
Program.cs -> CliApplication.RunAsync(args, stdout, stderr)
                |- parse errors        -> exit code 2
                |- unhandled exception -> exit code 1
                `- GreetCommand        -> Greeter (Core) -> stdout, exit code 0
                     `- CliLogging     -> stderr
```

- `Core` has no dependencies. It can be reused by a web API or a worker.
- `Cli` depends on `Core`. It translates arguments, results, and errors, and contains
  no logic of its own.
- `RunAsync` receives its writers, so most tests run in process. `ProcessTests` covers
  what only a real process shows: the separation of stdout and stderr, `--version`, and
  the exit code.

## Version flow

`Directory.Build.props` contains a development version. Everything that is released
gets the version from the tag:

| Build | Version | Commit |
| --- | --- | --- |
| `make build` | development version | added by the SDK from Git |
| `make package`, `release.yaml` | `scripts/package.sh <version>` passes `-p:Version` | added by the SDK from Git |
| container image | `VERSION` build argument | `REVISION` build argument, because the build context has no Git metadata |

`--version` prints `<version>+<commit>`.

## Build outputs

| Output | Form | Reason for the difference |
| --- | --- | --- |
| Release archive | self-contained single file per platform | users need no .NET installation |
| Container image | framework-dependent, on the chiseled .NET runtime image | the runtime is patched by updating the base image |

A self-contained executable contains the runtime that belongs to the SDK in
`global.json`. A security fix in .NET therefore needs an SDK update and a new release.

## Checks

| Layer | Catches |
| --- | --- |
| compiler, .NET analyzers, `dotnet format` | errors, risky patterns, style |
| tests with a coverage threshold | behavior, exit codes, stream separation |
| `packages.lock.json` in locked mode | changed or unexpected packages, by content hash |
| NuGet audit, dependency review | packages with known vulnerabilities, including transitive ones |
| CodeQL | vulnerable data flows in C# and workflows |
| Trivy | committed secrets, Dockerfile mistakes, image vulnerabilities |
| actionlint, zizmor, `docker build --check` | workflow and Dockerfile mistakes |
| OpenSSF Scorecard | weak repository practices |
| `scripts/check-docs.sh` | documentation that no longer matches the repository |

## Trust boundaries

| Context | Can access | Protection |
| --- | --- | --- |
| Pull request | read-only token; CodeQL can also upload results | no secrets, no publishing |
| Push to `main`, weekly schedule | the same, plus an identity token for Scorecard | no secrets, no publishing |
| `v*` tag | releases, packages, attestations, optional Docker Hub token | the commit must be on `main`, write permissions only in the publishing jobs, no restored caches |

Anyone who can push a `v*` tag can publish, so protect tags with a
[ruleset](ci-cd.md#repository-settings).

## Where versions live

| Version | Defined in | Updated by |
| --- | --- | --- |
| .NET SDK | `global.json` | Dependabot |
| SDK and runtime images | `Dockerfile` | Dependabot |
| NuGet packages | `Directory.Packages.props` | Dependabot |
| .NET tools | `.config/dotnet-tools.json` | Dependabot |
| GitHub Actions | workflows and `.github/actions/` | Dependabot |
| CI tools | `.config/tools.env` | by hand |
| Dev Container image | `.devcontainer/devcontainer.json` | by hand |
