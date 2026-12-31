# template-csharp

[![ci](https://github.com/ks6088ts/template-csharp/actions/workflows/ci.yaml/badge.svg?branch=main)](https://github.com/ks6088ts/template-csharp/actions/workflows/ci.yaml?query=branch%3Amain)
[![security](https://github.com/ks6088ts/template-csharp/actions/workflows/security.yaml/badge.svg?branch=main)](https://github.com/ks6088ts/template-csharp/actions/workflows/security.yaml?query=branch%3Amain)
[![docker](https://github.com/ks6088ts/template-csharp/actions/workflows/docker.yaml/badge.svg?branch=main)](https://github.com/ks6088ts/template-csharp/actions/workflows/docker.yaml?query=branch%3Amain)

A GitHub template repository for C# command-line applications. It contains a small CLI
and the parts that every project needs around it:

- **Code:** .NET LTS, System.CommandLine, analyzers with warnings as errors, xUnit
- **Dependencies:** central versions, lock files, vulnerability audit, Dependabot
- **Security:** CodeQL, dependency review, secret and image scanning, pinned actions
- **Delivery:** executables for Linux, macOS, and Windows, a non-root container image, SBOM,
  and build provenance
- **Knowledge:** [AGENTS.md](AGENTS.md) for AI coding agents, checked against the repository in CI

## Quick start

You need the .NET SDK version in [`global.json`](global.json) and GNU Make, or the
[Dev Container](.devcontainer/devcontainer.json).

```shell
make run ARGS="greet --name C#"
make ci-test
make help
```

To start your own project, follow [Using this template](docs/using-this-template.md).

## Documentation

- [Using this template](docs/using-this-template.md): renaming and maintenance
- [Development](docs/development.md): setup, commands, adding a command or package
- [CI/CD](docs/ci-cd.md): workflows, security gates, releases, repository settings
- [Architecture](docs/architecture.md): structure, version flow, trust boundaries
- [Decisions](docs/decisions.md): what was chosen or rejected, and why

## License

[MIT](LICENSE)
