# Fedora release lines

| Source branch | Kinoite base | Docker Hub update channel |
| --- | --- | --- |
| `fedora/43` | Fedora 43, pinned by digest (upstream EOL) | `docker.io/mwmahlberg/kinoite-workstation:43` |
| `fedora/44` | Fedora 44, pinned by digest | `docker.io/mwmahlberg/kinoite-workstation:44` |
| `fedora/45` | Fedora 45, pinned by digest | `docker.io/mwmahlberg/kinoite-workstation:45` |

`main` is the integration branch, not a publish channel. The existing `:43` tag stays in place and is advanced only by a successful, signed build from `fedora/43`. Historical Git tags/releases are unchanged. There is no moving `:latest` alias between Fedora majors.

Fedora 43 is past upstream end of life: continuing to build this repo’s image
updates does not restore Fedora security updates. A build still requires the
Fedora 43 base and its package repositories (or official archives) to be available.

## One-time setup after merging

Start from an up-to-date checkout of `main`. These commands intentionally fail
if the release branches already exist rather than overwrite them.

```bash
git switch main
git pull --ff-only
for version in 43 44 45; do
  git switch -c "fedora/$version" main || break
  bash .github/scripts/init-fedora-line.sh "$version" || break
  git add Dockerfile README.md README.de.md docs .task
  git commit -m "build: initialize Fedora $version release line" || break
  git push --set-upstream origin "fedora/$version" || break
done
```

The three initial pins were read from the upstream Quay major tags. The push
starts validation; it does not publish by default. Once branches exist, their
Dependabot PRs update the base pin through normal review. Require the image
check on each branch if configuring branch protection. Forward-port shared
changes from `main` by PR or cherry-pick; don't overwrite a release branch's
base pin or channel references.

## Publishing

After the first successful build for a branch, run **Publish Fedora image**
from Actions and select that branch. The workflow retains the existing
`DOCKER_USERNAME` and `DOCKER_PASSWORD` secrets. To publish on merges to
release branches automatically, set the repository variable
`PUBLISH_FEDORA_ON_PUSH` to `true` after confirming the first releases and
setting branch protection.

The workflow checks the branch against `Dockerfile`, builds amd64 and checks
the actual Fedora version before pushing a uniquely tagged candidate. It
signs and verifies that digest with Cosign, then moves only the matching major
tag. If the branch has advanced during the build, the candidate stays signed
but the channel is not moved. The old Dependabot / Git Flow / Git-tag workflow
chain is no longer needed; merging a dependency PR does not bypass review.
