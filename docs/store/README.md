# Google Play release

The one checklist for putting Slip Out on Google Play. Everything to paste or upload is in this folder.

- [listing.md](listing.md): store text, category, tags, contact details, "What's new"
- [app-content.md](app-content.md): answers for every declaration, with the reason for each
- [graphics/](graphics): icon, feature graphic, phone screenshots

| | |
| --- | --- |
| Package | `com.redbrickdev.slipout` (fixed for good by the first upload) |
| First Play version | 1.2.1, version code 10201 |
| File to upload | `slip-out-1.2.1.aab` from the v1.2.1 release, once step 1 is done |

## 1. Build the bundle

- [ ] Add the signing secrets to this repository if they are not there yet (Settings > Secrets and variables > Actions): `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS`, `RELEASE_KEY_PASSWORD`.
- [ ] Back up the keystore file and its password somewhere outside GitHub. Secrets can't be read back.
- [ ] Make this repository public (Settings > Danger Zone > Change visibility). While it is private, Actions needs a working payment method, and on 22 December 2026 the Release job did not start because of a billing problem. Building on your own PC (below) also works.
- [ ] Actions > **Release** > **Run workflow** with build `signed-check`. It checks the four secrets, then builds the signed bundle and checks its signature, package, version, target SDK, permissions and 16 KB alignment (`tools/check_bundle.sh`). It publishes nothing.
- [ ] Merge the 1.2.1 pull request. Merging does not publish anything: the workflow runs only for a published release or by hand.
- [ ] Actions > **Release** > **Run workflow** on `main`, tag `v1.2.1`, build `release`. It adds the APK and the `.aab` to the GitHub release.

## 2. Set up the app in Play Console

- [ ] **Create app.** Name from [listing.md](listing.md), English (United States), Game, Free.
- [ ] **App content.** Go through [app-content.md](app-content.md) from top to bottom.
- [ ] **Store settings.** Category, tags, contact email and website from [listing.md](listing.md).
- [ ] **Main store listing.** Name, short and full description from [listing.md](listing.md). From [graphics/](graphics): `icon-512.png`, `feature-graphic.png`, then `screenshot-1` to `screenshot-8` in order.
- [ ] **Countries.** Pick where the test and the release are available.

## 3. Closed test

Needed only for a personal developer account created after 13 November 2023. With any other account, skip to step 4.

- [ ] Testing > Closed testing > create a track and upload the `.aab`. Accept Play App Signing. This first upload ties the app to your upload key.
- [ ] Paste "What's new" from [listing.md](listing.md) and roll out.
- [ ] Add testers and send them the opt-in link. Ask at least 15 people, so that 12 stay.
- [ ] Keep at least 12 testers opted in for 14 days in a row. Anyone who leaves and rejoins starts again. Internal testing does not count.
- [ ] Ask testers to play and write down what they say. The application asks how they used the game and what you changed.
- [ ] Dashboard > **Apply for production access**. Google usually answers within 7 days.

## 4. Production

- [ ] Production > Create new release, with the latest `.aab` and "What's new", then send it for review.

## Sideloaded copies

With Play App Signing, Google signs the installed app with its own key unless you hand over yours. A phone that has the APK from GitHub then can't update to the Play version. It has to uninstall first, which erases progress. To avoid that, choose to use your own key when you set up Play App Signing, before the first release. That helps copies of 1.2.1 and later. Version 1.0.0 had a different key and has to be uninstalled either way.

## Every later upload

1. Raise `config/version` in `project.godot` and `version/code` in both presets of `export_presets.cfg`. The code comes from the name: 1.2.1 is 10201. A unit test fails if they don't match, and Play refuses a code it has already seen.
2. Add `docs/release-notes/v<version>.md`, merge, and run Release with the new tag. The bundle then goes to internal testing by itself once [play-upload.md](play-upload.md) is set up.
3. If the update adds network access, ads, analytics or purchases, first update [app-content.md](app-content.md), the Data safety form and the privacy policy.

## Building on your own PC

Needs Godot 4.6.3 with its Android export templates, JDK 17 and an Android SDK set in Editor Settings > Export > Android.

```sh
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/release.jks
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=<key alias>
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=<keystore password>
GODOT=/path/to/godot tools/build_release.sh      # tests, then build/slip-out.aab
```

`PLAY_BUILD=check tools/build_release.sh` tests the export with a throwaway key and deletes the result.

## Check by hand on a phone

- [ ] The new icon looks right on the home screen, in round and square shapes, and with themed icons turned on.
- [ ] Settings > Privacy policy opens the page in the browser, and Back returns to the game.
- [ ] Nothing important sits under the camera cutout or the gesture bar.
- [ ] Back works on every screen, and a level in progress is still there after closing the app.
- [ ] The 3D board runs smoothly on the slowest phone you have.
- [ ] If you can, open it on a tablet or foldable.

## Play rules, checked 22 December 2026

| Rule | Slip Out | Source |
| --- | --- | --- |
| New apps target Android 16 (API 36) since 31 August 2026 | targets 36 | [Target API level](https://support.google.com/googleplay/android-developer/answer/11926878) |
| Native code supports 16 KB memory pages on 64-bit devices | both arm64-v8a libraries in the Godot 4.6.3 template are aligned to 16 KB | [Page sizes](https://developer.android.com/guide/practices/page-sizes) |
| Privacy policy in Play Console and inside the app | Settings > Privacy policy, from 1.2.1 | [User data policy](https://support.google.com/googleplay/android-developer/answer/10144311) |
| Data safety form, even when nothing is collected | answers ready | [Data safety](https://support.google.com/googleplay/android-developer/answer/10787469) |
| New apps are uploaded as an Android App Bundle | `slip-out-1.2.1.aab` from step 1 | [App bundles](https://developer.android.com/guide/app-bundle) |
| Package name registered to a verified developer | automatic when the app is created in Play Console | [Developer verification](https://developer.android.com/developer-verification/guides/google-play-console) |
| Adaptive icon, logo 48 to 66 dp, with a monochrome layer | block is about 49 dp, all three layers set | [Adaptive icons](https://developer.android.com/develop/ui/views/launch/icon_design_adaptive) |
| Icon 512 x 512, 32-bit PNG | done | [Preview assets](https://support.google.com/googleplay/android-developer/answer/9866151) |
| Feature graphic 1024 x 500 and 2 to 8 screenshots, no alpha | done | [Preview assets](https://support.google.com/googleplay/android-developer/answer/9866151) |
| 12 testers for 14 days on newer personal accounts | step 3 | [Testing requirements](https://support.google.com/googleplay/android-developer/answer/14151465) |
