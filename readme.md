# 🔔 ntfy-android

OTIUM's build of [ntfy-android](https://github.com/binwiederhier/ntfy-android), the phone's only UnifiedPush distributor.

It is upstream's `fdroid` release at the `cfg.yml` tag, plus the patches in `patches/`, signed with the OTIUM release key and published to the OTIUM F-Droid repo.

Its app ID is `run.otium.ntfy`; the name on the phone stays ntfy. f-droid.org has upstream's `io.heckel.ntfy`, and F-Droid takes an app's updates only from its highest-ranked repo, which is never ours.

## Patches

- `0001-managed-config-default-server.patch` adds Android managed configuration with one key, `default_base_url`.
  - A device owner sets it with `DevicePolicyManager.setApplicationRestrictions`, which is what setup does with `https://ntfy.<owner domain>`.
  - ntfy applies it at app start, and again on `ACTION_APPLICATION_RESTRICTIONS_CHANGED`, so UnifiedPush registrations go to the home's server with no taps.
  - Upstream PR: [binwiederhier/ntfy-android#214](https://github.com/binwiederhier/ntfy-android/pull/214). Once upstream ships all patches, setup installs ntfy from f-droid.org and this repo goes.
- `0002-managed-config-default-login.patch` adds `default_username` and `default_password`, the login ntfy uses on that server.
  - The home's server lets only the phone's login read UnifiedPush topics.
  - A changed login replaces the old one, and ntfy reconnects with it.
  - Goes upstream once the first PR gets an answer.
- `0003-reconnect-during-sleep.patch` reconnects a dead connection while the phone sleeps, so messages don't wait for hours.
  - ntfy's own 77 s timeout only counts time the phone is awake. An alarm checks every 5 minutes instead, so a dead connection is replaced after about 6.5 minutes at most, if the network works.
  - Needs the battery optimization exemption that setup asks for; without it, Android holds the alarm back in deep sleep.
  - Covers ntfy's default connection type (JSON stream), not WebSocket.
- `0004-wake-lock-while-raising-app.patch` keeps the phone awake while ntfy starts a closed app to hand it a UnifiedPush message.
  - Without it the phone can fall asleep in between, and the message waits.
  - By Alex, unmerged upstream PR: [binwiederhier/ntfy-android#205](https://github.com/binwiederhier/ntfy-android/pull/205). Drop it once a release has it.
- `0005-restart-after-update.patch` starts ntfy again after it's updated.
  - Android stops an app when it replaces it; without this, no messages arrive until ntfy's next background job or until someone opens it.

## Build

```sh
OTIUM_RELEASE_KEYSTORE_B64=… OTIUM_RELEASE_KEYSTORE_PASSWORD=… ./build.sh
```

The APK and its versionCode (upstream's × 100 + `patchRevision`) land in `build/out/`. Bump `patchRevision` with every change to `patches/`. CI builds and publishes from `main`.

## License

- ntfy-android is by Philipp C. Heckel, under Apache-2.0: `LICENSE-ntfy`.
- OTIUM's own work here, the patches included, is under AGPL-3.0: `LICENSE`.
  - `0004` is Alex's, taken from upstream's PR, and stays under Apache-2.0.
- The build puts `LICENSE-ntfy` in the APK, and a notice at the top of every upstream file it changes.
