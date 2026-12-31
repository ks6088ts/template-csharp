# Development

## Setup

| Tool | Needed for |
| --- | --- |
| [.NET SDK](https://dotnet.microsoft.com/download), in the version of [`global.json`](../global.json) or a later patch of the same feature band | everything |
| GNU Make and Bash | the shortcuts below; on Windows use the Dev Container, WSL, or the `dotnet` commands in the [Makefile](../Makefile) |
| [actionlint](https://github.com/rhysd/actionlint), [zizmor](https://docs.zizmor.sh/) | `make lint-workflows` |
| [Trivy](https://trivy.dev/) | `make scan-fs`, `make sbom`, `make docker-scan` |
| Docker with Buildx | container targets |

CI uses the tool versions in [`.config/tools.env`](../.config/tools.env). Other
versions usually work locally.

The [Dev Container](../.devcontainer/devcontainer.json) contains the SDK, Make, and
access to the Docker daemon of the host.

## Commands

`make help` lists every target.

| Command | What it does |
| --- | --- |
| `make run ARGS="greet --name C#"` | run the CLI |
| `make format` | format code and apply style fixes |
| `make ci-test` | `format-check`, `docs-check`, and `coverage` (which builds and tests) |
| `make test` | tests without coverage |
| `make coverage` | tests, an HTML report in `artifacts/coverage/`, and the coverage threshold |
| `make audit` | fail on packages with known vulnerabilities |
| `make outdated` | list packages with newer versions |
| `make package` | release archive for this machine in `artifacts/dist/`; `RID=linux-x64` builds for another platform |
| `make ci-test-docker` | check, build, test, and scan the image |

Run one test class:

```shell
dotnet test --filter "FullyQualifiedName~GreeterTests"
```

## Add a command

1. Put the logic in `Core`, with unit tests.
2. Add a class in `src/TemplateCsharp.Cli/Commands/` with a `Create` method that returns
   a `Command`. Use `GreetCommand` as the example: validate options, write results to
   `InvocationConfiguration.Output`, and return an exit code.
3. Register it in `CliApplication.CreateRootCommand`.
4. Test its output, a usage error, and a failure in `CliApplicationTests`.
5. Run `make ci-test`.

## Add or update a package

1. Add the version to `Directory.Packages.props` and a `PackageReference` without a
   version to the project.
2. Run `make update-lock` and commit the lock files.
3. Run `make ci-test audit`.

Prefer what .NET already provides. Record a new application dependency in
[Decisions](decisions.md) if the reason is not obvious.

## Common problems

| Symptom | Cause and fix |
| --- | --- |
| `A compatible .NET SDK was not found` | Install the SDK version in `global.json` |
| `NU1004` during restore | The lock files are out of date; run `make update-lock` and review the difference |
| `NU1403` during restore | A package differs from the locked hash. Do not update the lock file before you know why |
| `NU1901` to `NU1904` | A package has a known vulnerability; update it, or pin a fixed transitive version |
| `NU1905` during `make audit` | The configured feed provides no vulnerability data; rely on the result in CI |
