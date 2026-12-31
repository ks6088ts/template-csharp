# AGENTS.md

Context for AI coding agents and a short orientation for people. This file holds
the map, the rules, and the recipes. Details are in [docs/](docs/).

## Purpose

`template-csharp` is a GitHub template for C# command-line applications. The `greet`
command is only an example. The value is in the structure around it: quality gates,
security checks, containers, and releases. Prefer simple, widely used, stable
solutions, because every project created from the template inherits them.

## Map

| Path | Role |
| --- | --- |
| `src/TemplateCsharp.Core/` | application logic; knows nothing about the console or the command line |
| `src/TemplateCsharp.Cli/CliApplication.cs` | command tree, error handling, exit codes |
| `src/TemplateCsharp.Cli/Commands/` | one class per command |
| `tests/TemplateCsharp.Core.Tests/` | unit tests |
| `tests/TemplateCsharp.Cli.Tests/` | in-process command tests, plus `ProcessTests` for the real executable |
| `Directory.Build.props` | settings of every project: framework, analyzers, lock files, version |
| `Directory.Packages.props` | every NuGet version |
| `Makefile` | every check; CI calls the same targets |
| `.config/tools.env` | versions and checksums of the CI tools |
| `scripts/` | release packaging, version and documentation checks, template renaming |
| `.github/workflows/` | described in [CI/CD](docs/ci-cd.md) |

Read before changing the related area:

- [Architecture](docs/architecture.md): structure, version flow, trust boundaries
- [Decisions](docs/decisions.md): what was chosen or rejected, why, and when to revisit
- [Development](docs/development.md): setup, commands, adding a command or package
- [CI/CD](docs/ci-cd.md): workflows, security gates, releases, repository settings
- [Using this template](docs/using-this-template.md): renaming and maintenance

## Commands

```shell
make format          # format code and apply style fixes
make ci-test         # format, documentation, build, tests, coverage; run before every commit
make update-lock     # after changing packages or project references
make lint-workflows  # after changing .github/
make ci-test-docker  # after changing Dockerfile or .dockerignore; needs Docker
make package         # after changing scripts/package.sh or publish settings
make help            # list all targets
```

If `dotnet` reports that no compatible SDK was found, install the version in
`global.json`. Do not edit `global.json` to match the machine.

## Rules

Code:

- stdout carries only command results. Logs and errors go to stderr.
- Exit codes are 0 for success, 1 for runtime errors, and 2 for usage errors.
- Commands write to `parseResult.InvocationConfiguration.Output`, never to `Console`.
- Validate options in the command, so mistakes become usage errors. Core still checks its own arguments.
- Create commands and options in factory methods. Keep no static mutable state.
- Log through `[LoggerMessage]` methods.
- Public members need XML documentation. Explain why in comments, not what.

Build and CI:

- Warnings are errors. Fix the cause, or suppress one rule in the smallest scope with a reason.
- Package versions go in `Directory.Packages.props`, never in a project file. Commit `packages.lock.json`.
- Put a new check in a `make` target and call that target from CI.
- Pin actions to a full commit SHA with a version comment, and base images to a digest.
- Workflows set `permissions: {}` and grant the minimum per job. Checkouts use
  `persist-credentials: false`. Pass `${{ }}` values to scripts through `env`.
- Release workflows restore no caches.
- List every job of `ci.yaml` in `needs` of `ci-ok`.
- The release tag is the only source of the version. Do not edit `<Version>` for a release.

## Change together

| When you change | Also update |
| --- | --- |
| a command or its output | tests in both levels, `DOCKER_EXPECTED_OUTPUT` in `Makefile` if it is the smoke test |
| a package or project reference | lock files with `make update-lock` |
| a project (add, rename, remove) | `template-csharp.slnx` |
| the assembly name | `Dockerfile`, `scripts/package.sh`, `NAME` in `release.yaml` |
| a release platform | `RuntimeIdentifiers` in `Directory.Build.props`, the matrix in `release.yaml` |
| files needed by the build | `COPY` in `Dockerfile`, `.dockerignore` |
| a workflow or job name | [CI/CD](docs/ci-cd.md), including the ruleset example |
| a design choice | [Decisions](docs/decisions.md) |

## Do not

- Lower a lint, scan, or coverage threshold to make a check pass.
- Push tags or run `make release-tag` unless the user asks for a release.
- Edit `packages.lock.json` by hand.
- Add a `nuget.config` for one environment: it overrides the feeds of every user.

## Maintaining this knowledge

Update the documentation in the same change as the code. Put each fact in one place
and link to it:

- a rule that every change must follow: this file
- structure: `architecture.md`; reasons: `decisions.md`; procedures: the other pages

Keep this file short, because agents load it in every session. Leave out what a quick
look at the code shows, and do not write version numbers in the text. Add a rule when
the same mistake happens twice, and delete it when a check enforces it.
`make docs-check` verifies links, headings, `make` targets, and workflow names.
`CLAUDE.md` only imports this file, so never edit it.
