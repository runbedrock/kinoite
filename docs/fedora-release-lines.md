# Fedora release lines

CI follows the three most recent stable Kinoite majors. It reads Fedora's
[release metadata](https://fedoraproject.org/releases.json), ignores beta and
Rawhide entries, and takes the newest major plus its two predecessors. It uses
the corresponding official Quay tags to obtain digest pins, not `latest`.

**Sync Fedora release lines** runs daily on the default branch and can also be
started from Actions. After a successful build and smoke test, it creates
missing `fedora/<major>` branches from `main` or fast-forwards their Dockerfile
pin when Quay updates. It does not merge shared changes automatically, bypass
branch protection, or delete historical branches or Docker Hub tags. A release
that drops out of the three-major window is not refreshed or republished.

Changes beyond the upstream pin still go through normal PR review. For a
validation check before merging to `main`, CI builds all three active majors;
a PR to a release branch builds only that branch's active major. An upstream
end-of-life major can still be in the window. That retains the project build
where its sources remain available, not Fedora security support.

## Publishing

Publication remains manual unless the repository variable
`PUBLISH_FEDORA_ON_PUSH` is set to `true`. With it enabled, the sync workflow
also dispatches publishing for an active tip that has not already published.
Merges to an active release branch can also trigger publication. No new secrets
are needed: the publisher uses the existing Docker Hub credentials.

The publisher checks the branch against `Dockerfile`, builds amd64 and checks
the actual Fedora version before pushing a uniquely tagged candidate. It
signs and verifies that digest with Cosign, then moves only the matching major
tag. If the branch advances during the build, the candidate stays signed
but the channel is not moved.
