# Oniro App Store

<img src="entry/src/main/resources/base/media/store_icon.png" width="128" alt="Oniro App Store icon" />

The Oniro App Store is the on-device app store for [Oniro](https://oniroproject.org/) and OpenHarmony. Use it to browse, install and update apps from the catalogue at [store.iparo.app](https://store.iparo.app).

This repository contains the store client, a native ArkTS app. It began as a fork of F-OH, which is where the repository name comes from.

## Screenshots

<p>
  <img src="screenshot/01.PNG" width="200" alt="Discover tab with popular and recently updated apps" />
  <img src="screenshot/03.PNG" width="200" alt="App page with downloads, size, version and description" />
  <img src="screenshot/05.PNG" width="200" alt="Library tab with available updates and installed apps" />
  <img src="screenshot/06.PNG" width="200" alt="Search results" />
</p>

## Features

- **Discover**: popular, recently updated and built-from-source apps, games, and browsing by tag.
- **Search** by name, developer or tag.
- **Library**: the store apps installed on the device, with single updates or *Update all*.
- **Install queue** with download progress and cancel. It installs both `.hap` packages and `.app` bundles.
- **App pages** with version history, a link to the source code, and trust details: verified developer, and the commit an app was built from.
- **Checksum verification**: packages from the Oniro catalogue are checked against the SHA-256 published by the store before they are installed.
- **Qmart catalogue** (optional, off by default): also lists HarmonyOS apps from Qmart, a third-party catalogue that Oniro does not review. Turn it on in Settings.
- **On watches**: one list of the apps made for watches, with search, install, updates and uninstall, laid out for small round and square screens. Phones list only the apps made for phones.
- Light and dark mode, in English and Simplified Chinese.

## Install

The store needs OpenHarmony 6.1 (API 23) or later. Download the `.hap` from the [latest release](https://github.com/eclipse-oniro4openharmony/f-oh/releases/latest) and install it with `hdc`:

```sh
hdc install <file>.hap
```

After that, the store lists its own updates in the Library tab.

## Publish your app

Apps reach the store in one of two ways:

- **From GitHub Actions**: add the [Oniro App Store workflow](https://github.com/eclipse-oniro4openharmony/oniro-app-store-actions) to your repository. Pushing a version tag then builds and publishes the app, and the listing gets the *Built from source* badge.
- **By upload**: sign in with GitHub at [store.iparo.app](https://store.iparo.app) and upload a `.hap` or `.app`.

## Build from source

You need:

- the [`oniro-app`](https://www.npmjs.com/package/@oniroproject/oniro-app) CLI and Java
- the OpenHarmony command-line tools (`oniro-app cmdtools install`)
- the OpenHarmony 6.1 **full** SDK (API 23)

The public SDK is not enough, because the store uses system APIs such as `@ohos.bundle.installer`. The release workflow, [`oniro-store.yml`](.github/workflows/oniro-store.yml), has the URL and SHA-256 of the full SDK it builds with. Download that archive and install it:

```sh
oniro-app sdk install --from-archive <archive>.tar.gz
```

Then sign, build and run the app from the root of this repository:

```sh
oniro-app sign --apl system_core
oniro-app build
oniro-app app install
oniro-app app launch
```

The store needs the `system_core` level for the `ohos.permission.INSTALL_BUNDLE` permission. `oniro-app sign` writes local signing settings to `build-profile.json5`; do not commit them.

To use another store server, change `STORE_HOST` and `STORE_URL` in [`Theme.ets`](entry/src/main/ets/common/Theme.ets). The server API is documented at [store.iparo.app/docs](https://store.iparo.app/docs).

## Release

1. Increase `versionCode` and set `versionName` in [`AppScope/app.json5`](AppScope/app.json5), then merge the change into the `oniro` branch.
2. Tag that commit with the version and push the tag, for example `git tag -a v1.2.3 -m "Release 1.2.3" && git push origin v1.2.3`.

The workflow builds and signs the app, creates the GitHub release and submits the version to the store. It goes live once a store admin approves it.

## License

The Oniro App Store is free software under the [GNU General Public License v3.0](LICENSE).
