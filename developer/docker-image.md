# Building and publishing Docker images

Use `bin/release-image` to prepare, check and optionally publish an AOLV image.
Production deployment and database migration are separate operations.
The lower-level `bin/build-image` only builds an image.

## Prerequisites

- Bash, Git, Tar and Docker with a running Docker daemon.
- The system `sed` on Linux or macOS; GNU `sed` is not required.
- The core repository at `../hitobito`, next to this wagon repository.
- An `origin` remote in the core repository from which to fetch the selected tag.
- The required AOLV commit available locally.
- Git author identity configured for version-bump commits and annotated tags.
- For publishing, Docker registry authentication and push access to the wagon's
  `origin` remote.
- Builds target `linux/amd64`; Apple Silicon requires emulation.
  Build on a development machine, not the resource-constrained production host.

## Preparing a release

Commit the AOLV changes and complete compatibility testing for the selected core
version first. The command builds committed sources only, defaults to AOLV `HEAD`
and refuses tracked wagon changes. Untracked and ignored files are not included.
The AOLV version matches the selected core version. When necessary, the command
updates `lib/hitobito_aolv/version.rb` and commits only that file on the current
branch before pinning the source SHA. This also happens without `--publish`;
local preparation is not a read-only operation.

From the wagon directory, build, smoke-test and publish with one command:

```bash
CORE_DOCKERFILE_PATCH=docker/core-2.11.21-migrations.patch \
  bash bin/release-image 2.11.21 --publish
```

Omit `--publish` to prepare and check the release locally without publishing it:

```bash
CORE_DOCKERFILE_PATCH=docker/core-2.11.21-migrations.patch \
  bash bin/release-image 2.11.21
```

The command:

1. Fetches the exact core tag from `origin` without switching either checkout.
   The version is explicit; it does not select a "latest" release automatically.
2. Ensures the committed AOLV version matches the core version, creating a
   version-bump commit if needed. Resolves the final source revisions and builds
   with `bin/build-image`.
3. Checks the image's source labels and `linux/amd64` platform.
4. Runs an isolated container with networking disabled, no host mounts and a dummy
   secret. It checks Bundler dependencies, production Rails boot using NullDB,
   native PostgreSQL/ICU libraries, the reported AOLV version, the AOLV person
   extension, readable core/wagon migration files and compiled CSS/JS.
5. Creates an annotated wagon Git tag
   `aolv-core-<core-version>-<12-character-wagon-commit>`, pointing to the actual
   AOLV source commit, including any version bump. Its annotation records both
   full commits, the AOLV version, the Dockerfile patch fingerprint, the image tag
   and the immutable local image ID.
6. With `--publish`, pushes the verified image and then the Git tag to `origin`.
   Only after both succeed does stdout print the immutable registry reference,
   such as `gante/hitobito-aolv@sha256:...`. Retain that output for deployment.
   The tag publishes the version-bump commit; branch refs are not pushed.

The Docker tag is `<core-version>-<12-character-wagon-commit>`. The repository
defaults to `gante/hitobito-aolv`; override it with `IMAGE_REPOSITORY`.
`AOLV_COMMIT` selects an explicit local wagon revision; its version must already
match the selected core version. Explicit revisions are never modified, and a
mismatch aborts before building. Automatic bumps require a checked-out branch.
`CORE_DOCKERFILE_PATCH` supplies a reviewed runtime patch.

Re-running the same command, including adding `--publish` after local preparation,
reuses the image ID recorded in the Git tag and repeats verification. It does not
rebuild or overwrite the release tag. Keep the local image until publishing has
succeeded; a missing image fails rather than silently rebuilding. Conflicting
local or remote tags and changed release inputs also fail explicitly.
An automatic version-bump commit remains on the branch if a later build, check or
push fails. A retry uses that commit without creating another bump. A failed
version commit leaves its file changes visible for correction; nothing is reset
or amended automatically.

Publishing the image and Git tag is not atomic. If either push fails, the command
exits unsuccessfully without printing a deployment reference. Resolve the cause
and re-run the same command to retry using the same image.

These are image smoke checks, not a migration rehearsal or full application test
suite. Release tags identify image candidates, not production deployments.

## Building an image without release automation

This command preserves the supplied revisions exactly; it does not update the
wagon version or create commits. Use the release workflow above to prepare a
version-synchronized candidate.

From the wagon directory:

```bash
CORE_COMMIT=2.11.21 \
AOLV_COMMIT=f328ed1f2add1282a6b62ce2695bdf1e95907725 \
CORE_DOCKERFILE_PATCH=docker/core-2.11.21-migrations.patch \
IMAGE_TAG=gante/hitobito-aolv:2.11.21-f328ed1 \
  bash bin/build-image
```

The application changes have been tested using synthetic data. Verify the built
image separately before deployment.

`CORE_COMMIT` and `AOLV_COMMIT` are required. Commits and tags are resolved to
full commit IDs before export. `IMAGE_TAG` is optional and defaults to
`hitobito-aolv:build`. An existing local tag with the same name is reassigned.

Only files exported with `git archive` enter the build context. Uncommitted
changes and local untracked files are excluded. The working directory is neither
switched to another revision nor modified. The temporary context is removed on
both success and failure.

The builder uses the Dockerfile from the selected core commit. The image labels
`org.hitobito.aolv.core-commit` and `org.hitobito.aolv.wagon-commit` contain the full
source revisions. Build output goes to stderr; stdout contains only the local
image ID after a successful build. This ID comes directly from the build, not a
subsequent tag lookup.

Source revisions are pinned, but base images and dependencies may change.
This does not guarantee bit-for-bit reproducible builds.

## Version-specific Dockerfile patches

`CORE_DOCKERFILE_PATCH` can point to a readable patch. Relative paths are resolved
against the current working directory. The patch is applied only to the temporary
core export; an incompatible patch aborts the build.
Exported and patched files retain permissions readable by the image's non-root
runtime user. The temporary build-context directory remains private.

### Core 2.11.21 saved-filter migration

Use [`docker/core-2.11.21-migrations.patch`](../docker/core-2.11.21-migrations.patch)
when upgrading to core 2.11.21. Its role-filter migration saves historical records
without running current model validations, which require the `visible` column
introduced by a later migration. Database write failures raise an exception.
Normal application validations are unchanged.

Set `CORE_DOCKERFILE_PATCH` for both release preparation and publishing retries.
The release tag records the patch fingerprint; a different patch requires a new
source commit and candidate. The builder applies the patch to the exported source
only, not the core checkout.

If upgrading stops at this migration, keep web and worker stopped. Build and
publish a patched candidate, update both service image digests, and rerun
`db:migrate wagon:migrate` using the replacement image. Do not mark the failed
migration applied, delete saved filters, or restart the old application against
the partially upgraded database.

### Core 2.4.16 runtime

The Trixie/ICU compatibility patch for core 2.4.16 is maintained in
[`docker/core-2.4.16.patch`](../docker/core-2.4.16.patch):

```bash
CORE_COMMIT=9cc6ed8ac288b716e1e7ef52d3c3e05b9d2cee4d \
AOLV_COMMIT=4e652ebac5cd1a6ab3fb56296ccedca566b71339 \
CORE_DOCKERFILE_PATCH=docker/core-2.4.16.patch \
IMAGE_TAG=gante/hitobito-aolv:2.4.16-4e652eb \
  bash bin/build-image
```

Do not use this patch with other core versions without reviewing it.

## Verification and publishing

Verify the built image before use and rehearse migrations with synthetic data.
The build requires neither production data nor production configuration.

The release command handles publishing and reports the registry digest. For a
manual build, publish separately with `docker push IMAGE_TAG` and record that
push's digest. Pin both web and worker to the same
`gante/hitobito-aolv@sha256:...` digest. The local image ID is not the registry
digest. Retain the previous production digest for rollback.

## Testing the builder

```bash
bundle exec rspec spec/bin/build_image_spec.rb
bundle exec rspec spec/migrations/rename_people_filter_role_kind_created_spec.rb
```

The standalone builder and release specs use temporary Git repositories, local
bare remotes and a Docker stub. They start neither Rails nor Docker and require
no database or external registry access.
The migration regression uses the wagon test database and checks saved filters
against the historical schema without `visible`.
