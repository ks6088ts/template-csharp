# CI/CD

## Workflows

| Workflow | Trigger | Does |
| --- | --- | --- |
| [`ci.yaml`](../.github/workflows/ci.yaml) | pull requests, `main` | format, documentation, and workflow checks; coverage; tests and release packaging on Linux, macOS, and Windows. `ci-ok` combines all jobs |
| [`security.yaml`](../.github/workflows/security.yaml) | pull requests, `main`, weekly | `policy` (secrets, misconfigurations), `dependency-review`, `vulnerabilities` (NuGet audit) |
| [`codeql.yaml`](../.github/workflows/codeql.yaml) | pull requests, `main`, weekly | code scanning of C# and workflows |
| [`scorecard.yaml`](../.github/workflows/scorecard.yaml) | `main`, weekly | OpenSSF Scorecard |
| [`docker.yaml`](../.github/workflows/docker.yaml) | pull requests, `main`, weekly, called by a release | check, build, test, and scan the image; publish it during a release |
| [`release.yaml`](../.github/workflows/release.yaml) | `vX.Y.Z` tag, manual | build and publish a release |
| [`copilot-setup-steps.yml`](../.github/workflows/copilot-setup-steps.yml) | used by the GitHub Copilot cloud agent | prepare its environment |

## Security gates

| Check | Pull request | `main`, weekly | Release |
| --- | --- | --- | --- |
| Secrets, misconfigurations | fails | fails | — |
| Vulnerable packages added by the pull request | fails (needs the dependency graph) | — | — |
| Known vulnerabilities in NuGet packages | warns | fails | — |
| Fixable HIGH and CRITICAL image vulnerabilities | warns | fails | fails |

The last two can appear without a code change, so they only warn on pull requests. A
red run on `main` or in the weekly schedule means that a package or a base image needs
an update. CodeQL reports alerts on the pull request; to make them block merging, add
a code scanning rule to the ruleset.

Without the dependency graph, `dependency-review` passes with a warning and checks
nothing. Apply the [repository settings](#repository-settings) to turn it on.

## Release

1. Merge everything into `main` and wait for CI.
2. Run `make release-tag VERSION=1.2.3`. It checks the version and the branch, then
   pushes the tag `v1.2.3`. A version such as `1.2.3-rc.1` becomes a prerelease and does
   not move the `latest` image tag.
3. `release.yaml` checks that the tag is on `main` and builds:
   - self-contained archives for Linux, macOS, and Windows
   - a CycloneDX SBOM of the NuGet packages (the bundled .NET runtime is not listed)
   - `linux/amd64` and `linux/arm64` images in `ghcr.io/<owner>/<repo>`
   - `SHA256SUMS`, build provenance, and SBOM attestations
4. The GitHub release is published last, when all files are attached.

If a run fails, fix the cause and re-run the failed jobs, or start the workflow
manually with the same tag. A published release is never changed; release a new version
instead.

Verify a download. Attestations exist only for public repositories:

```shell
sha256sum --check --ignore-missing SHA256SUMS
gh attestation verify <archive> --repo <owner>/<repo>
gh attestation verify <archive> --repo <owner>/<repo> --predicate-type https://cyclonedx.org/bom
gh attestation verify oci://ghcr.io/<owner>/<repo>:1.2.3 --repo <owner>/<repo>
```

To publish to Docker Hub as well, create a repository with the same name and set both
secrets. Setting only one fails the release.

```shell
gh secret set DOCKERHUB_USERNAME
gh secret set DOCKERHUB_TOKEN
```

## Repository settings

GitHub does not copy settings to repositories created from a template. An administrator
applies them once per repository. Some need a paid plan in private repositories. `gh`
fills in `{owner}` and `{repo}`.

```shell
# Dependency graph, Dependabot alerts, and security updates
gh api -X PUT 'repos/{owner}/{repo}/vulnerability-alerts'
gh api -X PUT 'repos/{owner}/{repo}/automated-security-fixes'
# Secret scanning with push protection
gh repo edit --enable-secret-scanning --enable-secret-scanning-push-protection
# Private vulnerability reporting
gh api -X PUT 'repos/{owner}/{repo}/private-vulnerability-reporting'
# Published releases and their tags cannot be changed
gh api -X PUT 'repos/{owner}/{repo}/immutable-releases'
# Reject actions that are not pinned to a commit SHA
gh api -X PUT 'repos/{owner}/{repo}/actions/permissions' \
  -F enabled=true -f allowed_actions=all -F sha_pinning_required=true
# Label used by the release notes; the others exist by default
gh label create breaking-change --color B60205 --description "Breaking change"
```

Leave the CodeQL default setup off, because it conflicts with `codeql.yaml`.

Protect `main`. Raise `required_approving_review_count` when more than one person
maintains the repository:

```shell
gh api -X POST 'repos/{owner}/{repo}/rulesets' --input - <<'JSON'
{
  "name": "main",
  "target": "branch",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["~DEFAULT_BRANCH"], "exclude": [] } },
  "rules": [
    { "type": "deletion" },
    { "type": "non_fast_forward" },
    {
      "type": "pull_request",
      "parameters": {
        "required_approving_review_count": 0,
        "dismiss_stale_reviews_on_push": true,
        "require_code_owner_review": false,
        "require_last_push_approval": false,
        "required_review_thread_resolution": true
      }
    },
    {
      "type": "required_status_checks",
      "parameters": {
        "strict_required_status_checks_policy": false,
        "required_status_checks": [
          { "context": "ci-ok" },
          { "context": "policy" },
          { "context": "dependency-review" },
          { "context": "image" },
          { "context": "analyze (actions)" },
          { "context": "analyze (csharp)" }
        ]
      }
    }
  ]
}
JSON
```

Protect release tags, so that only administrators can create, move, or delete them:

```shell
gh api -X POST 'repos/{owner}/{repo}/rulesets' --input - <<'JSON'
{
  "name": "release-tags",
  "target": "tag",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["refs/tags/v*"], "exclude": [] } },
  "bypass_actors": [{ "actor_id": 5, "actor_type": "RepositoryRole", "bypass_mode": "always" }],
  "rules": [{ "type": "creation" }, { "type": "update" }, { "type": "deletion" }]
}
JSON
```
