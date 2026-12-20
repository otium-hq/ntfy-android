# 🔔 ntfy-android

OTIUM's build of [ntfy-android](https://github.com/binwiederhier/ntfy-android), the phone's only UnifiedPush distributor.

It is upstream's `fdroid` release at the `cfg.yml` tag, plus the patches in `patches/`, signed with the OTIUM release key and published to the OTIUM F-Droid repo.

## Patches

- `0001-managed-config-default-server.patch` adds Android managed configuration with one key, `default_base_url`.
  - A device owner sets it with `DevicePolicyManager.setApplicationRestrictions`, which is what setup does with `https://ntfy.<owner domain>`.
  - ntfy applies it at app start, and again on `ACTION_APPLICATION_RESTRICTIONS_CHANGED`, so UnifiedPush registrations go to the home's server with no taps.
  - Upstream PR: [binwiederhier/ntfy-android#214](https://github.com/binwiederhier/ntfy-android/pull/214). Once upstream ships it, setup installs ntfy from f-droid.org and this repo goes.

## Build

```sh
OTIUM_RELEASE_KEYSTORE_B64=… OTIUM_RELEASE_KEYSTORE_PASSWORD=… ./build.sh
```

The APK and its versionCode land in `build/out/`. CI builds and publishes from `main`.
