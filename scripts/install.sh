#!/bin/zsh
# Builds Otto, signs it, installs it in Applications, links the otto command and starts it.
#
# Which certificate signs Otto matters, because macOS ties Otto's permissions to the signature:
#   1. If OTTO_SIGN_IDENTITY is set, that certificate is used:
#        OTTO_SIGN_IDENTITY="Apple Development: Your Name (ABCDE12345)" scripts/install.sh
#   2. Otherwise the first "Apple Development" certificate in your keychain is used. The identifier and the
#      certificate stay the same from build to build, so macOS keeps Otto's permissions across reinstalls.
#   3. With no certificate, Otto is signed ad hoc. It runs, but macOS takes every rebuild for a new app,
#      so Otto's permissions have to be turned on again after each install.
set -euo pipefail
# Any step that fails stops the script. Say so, so a stopped install can't pass for a finished one.
trap 'echo "install.sh stopped at line $LINENO before finishing." >&2' ZERR
cd "${0:A:h}/.."

IDENTITY="${OTTO_SIGN_IDENTITY:-}"
if [[ -z "$IDENTITY" && "$(security find-identity -v -p codesigning 2>/dev/null || true)" =~ '"(Apple Development: [^"]+)"' ]]; then
  IDENTITY=$match[1]
fi
if [[ -z "$IDENTITY" ]]; then
  IDENTITY="-"
  echo "No signing certificate found, so Otto is signed ad hoc: turn its permissions on again after each install."
fi
APP=build/Otto.app

swift build -c release
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Helpers" "$APP/Contents/Resources"
cp Resources/Info.plist "$APP/Contents/Info.plist"
# A new build number on every install. macOS saves app icons under the app's version, so with the same number a
# changed icon keeps showing the old picture. (The Dock's own copy, used by the Apps view, is handled further down.)
# The version people see (1.0) stays.
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion 1.$(date +%y%m%d.%H%M%S)" "$APP/Contents/Info.plist"
cp .build/release/OttoApp "$APP/Contents/MacOS/Otto"
cp .build/release/otto "$APP/Contents/Helpers/otto"

# The icon. Resources/Otto.icon is an Icon Composer document; actool turns it into the layered macOS icon
# (Assets.car) and a flat Otto.icns. Info.plist already names both, so actool's partial plist isn't needed.
# actool comes with Xcode, not with the command line tools alone; without it Otto gets the plain app icon.
# The paths are absolute because actool hands the work to a helper that may still be running from another folder.
if xcrun --find actool >/dev/null 2>&1; then
  if ! ACTOOL_SAID=$(xcrun actool "$PWD/Resources/Otto.icon" --compile "$PWD/$APP/Contents/Resources" --app-icon Otto \
      --platform macosx --target-device mac --minimum-deployment-target 27.3 \
      --output-partial-info-plist "$PWD/build/icon-partial.plist" 2>&1); then
    echo "$ACTOOL_SAID"
    echo "actool couldn't compile the icon, so nothing was installed."
    exit 1
  fi
else
  echo "actool isn't installed (it comes with Xcode), so Otto gets the plain app icon."
fi

codesign --force --options runtime --timestamp=none --identifier com.brandonperko.otto.cli \
  --sign "$IDENTITY" "$APP/Contents/Helpers/otto"
codesign --force --options runtime --timestamp=none --sign "$IDENTITY" "$APP"
codesign --verify --strict "$APP"

# Quit the running copy (only Otto itself), replace it, link the command and start it again.
pkill -x Otto && sleep 0.5 || true
rm -rf /Applications/Otto.app
cp -R "$APP" /Applications/Otto.app
# The copy in build/ has done its job. Left there, Spotlight finds it and the Apps view shows a second Otto.
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$PWD/$APP" >/dev/null 2>&1 || true
rm -rf "$APP"

# The Apps view is drawn by the Dock, which keeps its own copy of every app's icon in a cache file that a new build
# number doesn't reach. When Otto's icon has changed since the last install, delete that file and restart the Dock so
# it draws the new icon. The Dock rebuilds the file; it flickers once and no windows move.
ICON_SUM=$(cd Resources/Otto.icon && find . -type f -print0 | sort -z | xargs -0 shasum | shasum | cut -d' ' -f1)
if [[ "$ICON_SUM" != "$(cat build/icon.sum 2>/dev/null)" ]]; then
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f /Applications/Otto.app
  rm -f "$(getconf DARWIN_USER_CACHE_DIR)com.apple.dock.iconcache"
  killall Dock 2>/dev/null || true
  echo "$ICON_SUM" > build/icon.sum
  echo "Otto's icon changed, so the Dock was restarted to show it."
fi

# The otto command goes in Homebrew's command folder when there is one, since that is already on the terminal's path.
if [[ -d /opt/homebrew/bin && -w /opt/homebrew/bin ]]; then
  ln -sf /Applications/Otto.app/Contents/Helpers/otto /opt/homebrew/bin/otto
  echo "Installed /Applications/Otto.app and linked /opt/homebrew/bin/otto."
else
  echo "Installed /Applications/Otto.app. For the otto command, link it into a folder on your terminal's path:"
  echo "  ln -s /Applications/Otto.app/Contents/Helpers/otto <folder>/otto"
fi
open -g /Applications/Otto.app
