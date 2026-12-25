#!/usr/bin/env bash
# Builds ntfy-android's fdroid release at the cfg.yml tag with patches/ applied, signed with the OTIUM release key, into build/out/.
# Needs docker, OTIUM_RELEASE_KEYSTORE_B64 and OTIUM_RELEASE_KEYSTORE_PASSWORD. Used by CI and for local runs.
set -euo pipefail
cd "$(dirname "$0")"

TAG=$(awk -F': *' '$1 == "ntfyTag" { print $2 }' cfg.yml)
REVISION=$(awk -F': *' '$1 == "patchRevision" { print $2 }' cfg.yml)
# Reason: f-droid.org has io.heckel.ntfy too, and F-Droid only updates an app from its highest-ranked repo, never ours
APP_ID=run.otium.ntfy
CACHE="${NTFY_BUILD_CACHE:-$HOME/.cache/ntfy-android}"
IMAGE="otium/ntfy-android-builder:$(sha256sum Dockerfile | cut -c1-12)"

docker image inspect "$IMAGE" > /dev/null 2>&1 || docker build -t "$IMAGE" .
rm -rf build && mkdir -p build/out "$CACHE"
git -c advice.detachedHead=false clone -q --depth 1 --branch "$TAG" https://github.com/binwiederhier/ntfy-android.git build/ntfy
git -C build/ntfy apply "$PWD"/patches/*.patch
# Reason: upstream's versionCode alone wouldn't grow when only our patches change, so 63 at revision 2 ships as 6302
UPSTREAM_CODE=$(awk '$1 == "versionCode" { print $2 }' build/ntfy/app/build.gradle)
CODE=$((UPSTREAM_CODE * 100 + REVISION))
sed -i "s/versionCode $UPSTREAM_CODE\$/versionCode $CODE/" build/ntfy/app/build.gradle
sed -i "s/applicationId \"io.heckel.ntfy\"\$/applicationId \"$APP_ID\"/" build/ntfy/app/build.gradle
# Reason: upstream's Apache-2.0 asks for its text in what we ship, and a notice in every file we changed
mkdir -p build/ntfy/app/src/main/assets && cp build/ntfy/LICENSE build/ntfy/app/src/main/assets/LICENSE-ntfy
NOTICE="Changed by OTIUM, see https://github.com/otium-hq/ntfy-android"
git -C build/ntfy diff --name-only | while read -r file; do
	case "$file" in
		*.xml) sed -i "0,/^<[a-z]/s|^<[a-z]|<!-- $NOTICE -->\n&|" "build/ntfy/$file" ;;
		*) sed -i "1i // $NOTICE" "build/ntfy/$file" ;;
	esac
done
echo "$OTIUM_RELEASE_KEYSTORE_B64" | base64 -d > build/release.jks
trap 'rm -f build/release.jks' EXIT

# Reason: the password goes in by name, so it never shows on docker's command line
docker run --rm -u "$(id -u):$(id -g)" \
	-v "$PWD/build:/work" -v "$CACHE:/cache" \
	-e HOME=/cache/home -e GRADLE_USER_HOME=/cache/gradle -e OTIUM_RELEASE_KEYSTORE_PASSWORD \
	-w /work/ntfy "$IMAGE" bash -euc "
		./gradlew --console=plain :app:assembleFdroidRelease
		bt=\$ANDROID_HOME/build-tools/36.0.0
		\$bt/apksigner sign --ks /work/release.jks --ks-key-alias otium-release --ks-pass env:OTIUM_RELEASE_KEYSTORE_PASSWORD \
			--out /work/out/$APP_ID.apk app/build/outputs/apk/fdroid/release/app-fdroid-release-unsigned.apk
		\$bt/apksigner verify /work/out/$APP_ID.apk
		\$bt/aapt2 dump badging /work/out/$APP_ID.apk > /work/badging
	"
grep -q "^package: name='$APP_ID' versionCode='$CODE' " build/badging || { echo "not $APP_ID $CODE but: $(head -1 build/badging)"; exit 1; }
echo "$CODE" > build/out/versionCode
echo "built $APP_ID $TAG versionCode $CODE"
