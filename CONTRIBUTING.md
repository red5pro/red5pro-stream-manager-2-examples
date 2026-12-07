# Contributing

## Branches and pull requests

- `main` is the default and release branch. It is protected: changes land
  only through a pull request with one approval and passing checks.
- Branch from `main`. Maintainers use `feature/<TICKET>`, e.g.
  `feature/DEV-1234`.
- Merge with a merge commit. Do not force-push `main`.
- Label emergency fixes `hotfix`. They still need a review and passing checks.

## Commit messages

- Subject: `<TICKET>: <Summary>` for maintainers, e.g.
  `DEV-1234: Add Grafana example`. External contributors write the
  summary only.
- Imperative mood, capitalized, no trailing period, about 72 characters.
- Add a body after a blank line when the change is not obvious: what changed
  and why, not how.
- The pull request title follows the same format.

## Checks

Every pull request to `main` runs these GitHub Actions jobs. All must pass.

| Job | What it runs |
| --- | --- |
| `ci-compose` | `docker compose config` for each example with its `.example.env` |
| `ci-shellcheck` | `shellcheck -S warning` on all `*.sh` |
| `ci-yaml` | `yamllint` with `.yamllint.yml` |
| `ci-actionlint` | `actionlint` on the workflows |
| `sast-trivy` | `trivy fs` misconfiguration and secret scan, severity HIGH and CRITICAL |
| `sast-gitleaks` | `gitleaks` on the commits of the pull request |

Run them locally before you push:

```bash
for d in */; do [ -f "${d}docker-compose.yml" ] && (cd "$d" && docker compose --env-file .example.env config -q); done
docker run --rm -v "$PWD:/mnt" -w /mnt koalaman/shellcheck:v0.12.0 -S warning $(git ls-files '*.sh')
docker run --rm -v "$PWD:/repo" -w /repo aquasec/trivy:0.77.0 fs --scanners misconfig,secret --severity HIGH,CRITICAL .
docker run --rm -v "$PWD:/repo" -w /repo zricethezav/gitleaks:v8.30.1 git --log-opts="origin/main..HEAD" /repo
```

## Content rules

- Never commit a real `.env`, secrets, tokens, real passwords, certificates or
  private keys. `.example.env` holds placeholders only.
- No internal links, customer names or environment details in code, docs,
  commit messages or pull request text. Examples use placeholders such as
  `your.red5pro-deploy.com`.
- Update the example's `README.md` and the root `README.md` when services,
  variables or setup steps change.
