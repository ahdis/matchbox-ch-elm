# matchbox-ch-elm
matchbox configured with ch-elm for validation


## how to install a new ch-elm ig or matchbox version

Start the `Create a release` workflow on `main` (Actions → Create a release → Run workflow) with

- `matchbox`: the new matchbox version, e.g. `v4.1.22` (its image must be in Google Artifact Registry)
- `chelm`: the new ch-elm version, e.g. `1.16.0`, or `cibuild` for the current ci-build
- `note`: an additional line for the changelog entry

```bash
gh workflow run release.yml --repo ahdis/matchbox-ch-elm --ref main -f matchbox=v4.1.22 -f chelm=1.16.0
```

It updates `Dockerfile`, `src/ch.fhir.ig.ch-elm.tgz`, `src/application.yaml`, this README and `changelog.md`
(`.github/scripts/prepare-release.sh`), checks that the image builds, pushes the release commit to `main`, creates the
tag and the GitHub release and builds the image. You get a message on Zulip when the image is available in the
registry.

A release is named after its versions, `<ch-elm version>-<matchbox version>`, e.g. `1.15.1-4.1.22`. A ch-elm ci-build
is named `<ch-elm version>-cibuild.<package date>-<matchbox version>`. Releases with a ch-elm ci-build or a matchbox
or ch-elm pre-release (e.g. `v5.0.0-rc1`) are pre-releases. A rebuild of versions that are already released, e.g. for
a config change or OS updates, gets `-r2`, `-r3`, … and needs a `note`.

New versions: [matchbox releases](https://github.com/ahdis/matchbox/releases) and the
[ch-elm package list](https://fhir.ch/ig/ch-elm/package-list.json).

When the config needs changes (e.g. for a new matchbox major version), commit them to `main`, then run the workflow
(with the new versions, or without if you updated them by hand). If the workflow fails before it pushes, nothing is
published. If it fails later, run it again: it releases the pushed commit. Don't tag by hand, and don't move or delete
a published tag.

Releases up to `1.15.1-cibuild2` used a separate version number (e.g. `1.15.6`).

## Suppressed errors

`suppressError` in `src/application.yaml` removes these errors from every validation:

| Error | Since | Why | Remove |
| --- | --- | --- | --- |
| `dr-comp-type` of `Bundle-eu-lab` | `1.16.0-5.0.2-r2` | Since matchbox 5.0.1, documents fail when the codings of `Composition.type` and `DiagnosticReport.code` differ in an element such as `version` or `display` ([#18](https://github.com/ahdis/matchbox-ch-elm/issues/18)) | when the labs have fixed their documents. It ends by itself when ch-elm no longer uses `hl7.fhir.eu.laboratory#0.1.1` |

Senders don't see a suppressed error. To validate without the configured suppressions, add `suppressErrors=none` to the
request, e.g. `$validate?profile=http://fhir.ch/ig/ch-elm/StructureDefinition/PublishDocumentReference&suppressErrors=none`.

## Build container for matchbox configured with ch-elm

```
docker build --progress=plain -t matchbox-ch-elm .
docker run -d --name matchbox-ch-elm -p 8080:8080 matchbox-ch-elm
docker logs matchbox-ch-elm --follow 
```

after startup matchbox will be available at
http://localhost:8080/matchboxv3/


## Download image from the GitHub Container registry

by release, by `<ch-elm version>-<matchbox version>` (the latest build of it, including `-rN` rebuilds) or by ch-elm
version (its latest stable build)

```
docker run -d --name matchbox-ch-elm -p 8080:8080 ghcr.io/ahdis/matchbox-ch-elm:1.16.0-5.0.3
docker run -d --name matchbox-ch-elm -p 8080:8080 ghcr.io/ahdis/matchbox-ch-elm:1.16.0
```

Images up to `1.15.1-5.0.0-rc2` listen on port 80 instead of 8080, run them with `-p 8080:80`.

Releases up to `1.15.1-cibuild` are also in the Google Artifact Registry
(`europe-west6-docker.pkg.dev/ahdis-ch/ahdis/matchbox-ch-elm:<version>`), newer ones only on ghcr.io.

## SBOM of the image

Releases after `1.16.0-5.0.2` carry an SPDX SBOM per platform as an attestation: the operating system packages, the
Java runtime and the Java libraries. To save the one for amd64:

```
docker buildx imagetools inspect ghcr.io/ahdis/matchbox-ch-elm:<release> --format '{{ json (index .SBOM "linux/amd64").SPDX }}' > sbom.spdx.json
```

Use `linux/arm64` for the arm64 image.

To check it for known vulnerabilities, use a scanner that reads the operating system from it, such as
[Grype](https://github.com/anchore/grype) (`grype sbom:sbom.spdx.json`). `trivy sbom` doesn't find the operating
system in this SBOM (it warns `Unsupported os`) and checks only the Java libraries. With Trivy, scan the image itself:

```
trivy image ghcr.io/ahdis/matchbox-ch-elm:<release>
```
