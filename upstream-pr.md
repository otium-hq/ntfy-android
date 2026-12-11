Title: Android: managed configuration for the default server (default_base_url)

Refs #440.

## Problem

There's no way to preset the default server on a phone that an organisation or family admin sets up: no deep link (#440), and the backup import needs the file picker. On a managed phone, the user has to type the server URL before UnifiedPush apps register, and until then registrations go to ntfy.sh.

## Change

This adds Android's standard [managed configurations](https://developer.android.com/work/managed-configurations) (app restrictions) with one key, `default_base_url`.

- `res/xml/app_restrictions.xml` declares the key, and the manifest points to it with `android.content.APP_RESTRICTIONS`. MDMs and device owners discover it from there.
- `Application.onCreate` applies it through the existing `repository.setDefaultBaseUrl()`, and so does a not-exported receiver for `ACTION_APPLICATION_RESTRICTIONS_CHANGED`.
- With no managed configuration, nothing changes.

The patch adds about 20 lines, needs no new dependency and no new permission, and doesn't touch the play flavor.

## Tested

On an Android 16 emulator, with a device owner app calling `DevicePolicyManager.setApplicationRestrictions(admin, "io.heckel.ntfy", {default_base_url: <self-hosted>})`:

1. Install ntfy, set the configuration, and launch ntfy. Logcat shows `Applying managed default server …`.
2. Register the UnifiedPush example app (org.unifiedpush.example). The endpoint is on the self-hosted server, with no chooser and no taps in ntfy.
3. POST to the endpoint. The notification arrives in about a second.

## Out of scope

Credentials, as `default_user` and `default_password` keys (see #1590). They'd fit the same mechanism and could follow if you want them.
