# Building the installer and publishing releases

The development build compiles the Swift UI, Vision document extractor and optional Foundation Models helper. Building before testing enables the OCR acceptance test. For a combined installer run `scripts/setup.sh release` from a clean checkout. It fetches the notarized GPU Pipeline 0.3.3 release pinned in [prepare-pipeline.sh](../scripts/prepare-pipeline.sh) and checks its SHA-256, signature and stapled ticket. [package.sh](../scripts/package.sh) combines both components, checks package contents, probes the packaged service over a temporary socket and generates a checksum in `dist/`. The smoke test runs a temporary process without installing any login services.

## Publish a release

Stay on the reviewed main commit while preparing the draft. GitHub Actions rebuilds the tagged source and runs the tests and benchmark. It checks the draft installer’s signature, stapled ticket, version and resources before publishing. Set the repository variable `APPLE_TEAM_ID` to the same team ID you use locally. Tags with a suffix such as `-dev` publish as prereleases. Signing credentials stay on your Mac.

1. Update `App/Contents/Resources/app_version.json`, merge the reviewed changes and check out the exact main commit to release. Use a clean build directory.
2. Set `APPLE_TEAM_ID` to your team ID. Set `APP_SIGN_ID` and `INSTALLER_SIGN_ID` to the Developer ID Application and Installer identities in your keychain. Set `NOTARY_PROFILE` to a notarytool keychain profile, or set `ASC_PRIVATE_KEY_PATH`, `ASC_KEY_ID` and `ASC_ISSUER_ID` locally. Never commit certificates, keys or credential files.
3. Run the commands below. Prepare the draft before pushing the tag. The release job requires the draft and publishes versions with suffixes as prereleases. If verification fails, the draft stays private. Inspect the Actions log, correct the cause and rerun the failed job.

```sh
scripts/setup.sh release
scripts/check.sh
scripts/notarize.sh
scripts/verify-release.sh
version=$(plutil -extract version raw App/Contents/Resources/app_version.json)
pkg="dist/LLM-Studio-$version-arm64.pkg"
gh release create "v$version" --draft --target "$(git rev-parse HEAD)" --title "LLM Studio $version" --generate-notes "$pkg" "$pkg.sha256"
git tag "v$version"
git push origin "v$version"
```

Before tagging, test a fresh install and an upgrade on a disposable Mac. Verify skip, small and large selections, offline failure, rerunning setup without duplicates, preservation of existing entries, a queued prompt after login and a launch without Apple Intelligence.
