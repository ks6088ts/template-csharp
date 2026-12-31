# Using this template

## Start a project

1. Create a repository with **Use this template** and clone it.
2. Rename the solution, projects, namespaces, command, and links. The script needs Bash,
   Perl, and a clean working tree:

   ```shell
   scripts/rename.sh OrderTool order-tool
   make format ci-test
   ```

3. Replace the `greet` command (see [Add a command](development.md#add-a-command)). Then set
   `DOCKER_COMMAND` and `DOCKER_EXPECTED_OUTPUT` in the `Makefile` to a command that works
   without network access.
4. Rewrite the purpose in [`AGENTS.md`](../AGENTS.md) and the introduction in
   [`README.md`](../README.md). Delete rules and decisions that do not apply.
5. Check the copyright holder in [`LICENSE`](../LICENSE).
6. If the owner of the repository has no `.github` repository with community files, add
   `SECURITY.md`, `CONTRIBUTING.md`, and issue and pull request templates.
7. Apply the [repository settings](ci-cd.md#repository-settings).

## Maintenance

Dependabot proposes weekly updates for everything except the entries marked "by hand" in
[Where versions live](architecture.md#where-versions-live).

- **.NET SDK.** Merge the `global.json` and `Dockerfile` updates soon after each other. Each
  passes on its own. After a .NET security release, also publish a new release, because the
  executables contain the runtime.
- **NuGet.** If a pull request fails with `NU1004`, run `make update-lock` on its branch.
- **CI tools.** Update the version and the SHA-256 in `.config/tools.env` together. Take the
  checksum from the release page, and wait a week after the release.
- **Dev Container image.** Check the tag from time to time. The SDK itself follows
  `global.json`.

## Move to the next LTS release

Dependabot ignores major .NET updates, because these must change together:

1. `global.json`, and `TargetFramework` in `Directory.Build.props`
2. `Microsoft.Extensions.*` and `System.CommandLine` in `Directory.Packages.props`
3. both images in the `Dockerfile` (tag and digest), and the Dev Container image
4. `make update-lock format ci-test ci-test-docker`
