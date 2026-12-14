#!/bin/bash
# Build SRB2MEM for iOS (armv7 + arm64) against the iOS 9.3 SDK and package an unsigned .ipa.
# Run on a Mac (Xcode 13.x or older is needed for armv7 / iOS 9 targets), or any box with
# an iOS-capable clang + cctools-port. Usage:
#   SDK=/path/to/iPhoneOS9.3.sdk ./ios/build_ios.sh
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
SDK=${SDK:?set SDK=/path/to/iPhoneOS9.3.sdk}
MINVER=9.0
ARCHS=${ARCHS:-"armv7"}   # legacy default: iOS 8/9 devices are 32-bit; add arm64 if you want
# Cross (Linux) mode: CROSS=1 uses upstream clang + cctools-port tools. Otherwise Xcode's xcrun.
if [ "${CROSS:-0}" = 1 ]; then
  CC=${CC:-clang}; LIPO=${LIPO:-lipo}
  archflag() { echo "-target $1-apple-ios$MINVER -fuse-ld=${LD64:?set LD64=path to ld64}"; }
else
  CC=${CC:-"xcrun -sdk iphoneos clang"}; LIPO=${LIPO:-"xcrun lipo"}
  archflag() { echo "-arch $1"; }
fi
BUILD=$ROOT/ios/build; mkdir -p $BUILD

# ---- 1. SDL2 + SDL2_mixer static libs (one per arch) -----------------------------------------
# Needs: ios/deps/SDL (release-2.28.x) and ios/deps/SDL2_mixer. Fetch once:
#   git clone --branch release-2.28.5 --depth 1 https://github.com/libsdl-org/SDL ios/deps/SDL
#   git clone --branch release-2.8.0  --depth 1 https://github.com/libsdl-org/SDL_mixer ios/deps/SDL2_mixer
# Build SDL via its Xcode project (target "Static Library-iOS") with SDKROOT=$SDK:
#   xcodebuild -project ios/deps/SDL/Xcode/SDL/SDL.xcodeproj -target "Static Library-iOS" \
#     -sdk "$SDK" IPHONEOS_DEPLOYMENT_TARGET=$MINVER ARCHS="armv7 arm64" ONLY_ACTIVE_ARCH=NO \
#     CONFIGURATION_BUILD_DIR=$BUILD/sdl2 build
# SDL2_mixer: same with its Xcode/ project, or just disable codecs you don't need and build
# with the same flags (MOD/OGG via libxmp-lite/stb_vorbis are bundled, no extra deps).
SDL_INC=$ROOT/ios/deps/SDL/include
MIX_INC=$ROOT/ios/deps/SDL2_mixer/include
SDL_LIB=${SDL_LIB:-$BUILD/sdl2/libSDL2.a}
MIX_LIB=${MIX_LIB:-$BUILD/sdl2/libSDL2_mixer.a}

# ---- 2. engine sources (same list as the Android build) ---------------------------------------
SRCS=$(sed -n '/LOCAL_SRC_FILES/,/^$/p' app/src/main/jni/src/Android.mk \
  | grep -o '\$(SRB2_REL)/[A-Za-z0-9_/]*\.c' | sed 's#\$(SRB2_REL)/##' \
  | grep -v android_crash | grep -v '^android/')
SRCS="$SRCS"
CFLAGS="-isysroot $SDK -miphoneos-version-min=$MINVER -O2 -fsigned-char -fwrapv -fno-strict-aliasing -fcommon -w \
 -include sdl2/sdl12_shim.h -I$SDL_INC -I$MIX_INC -Isrb2src -Isrb2src/sdl \
 -DSDL -DHAVE_SDL -DHAVE_MIXER -DUNIXCOMMON -DNOASM -DNONX86 -DNOPIX -DNOTERMIOS -DNOIPX \
 -DLOGMESSAGES -DDEFAULTDIR=\"srb2\" \
 -Wno-implicit-function-declaration -Wno-int-conversion -Wno-implicit-int -Wno-incompatible-pointer-types"
# NOTE: do NOT define -DLINUX on iOS (that's Android/Linux only).

for A in $ARCHS; do
  O=$BUILD/obj-$A; mkdir -p $O
  for f in $SRCS; do
    mkdir -p "$O/$(dirname $f)"
    $CC $(archflag $A) $CFLAGS -c srb2src/$f -o $O/${f%.c}.o
  done
  # srb2src/android/i_cdmus.c is a stub CD driver; reuse it
  $CC $(archflag $A) $CFLAGS -c srb2src/android/i_cdmus.c -o $O/i_cdmus.o
  $CC $(archflag $A) $CFLAGS -c ios/ios_paths.m -o $O/ios_paths.o
  $CC $(archflag $A) -isysroot $SDK -miphoneos-version-min=$MINVER -o $BUILD/SRB2MEM-$A \
    $(find $O -name '*.o') $SDL_LIB $MIX_LIB \
    -framework UIKit -framework Foundation -framework CoreGraphics -framework QuartzCore \
    -framework OpenGLES -framework AudioToolbox -framework AVFoundation -framework CoreAudio \
    -framework CoreMotion -framework GameController -framework CoreFoundation -lz -lm -lc++ ${LDFLAGS_EXTRA:-}
done
$LIPO -create $BUILD/SRB2MEM-* -output $BUILD/SRB2MEM

# ---- 3. .app bundle + unsigned .ipa -----------------------------------------------------------
APP=$BUILD/Payload/SRB2MEM.app; rm -rf $BUILD/Payload; mkdir -p $APP
cp $BUILD/SRB2MEM $APP/; cp ios/Info.plist $APP/
[ -d gamedata ] && cp gamedata/* $APP/ 2>/dev/null || true   # srb2.wad zones.dta soar.dta drill.dta music.dta rings.wpn *.plr
command -v ldid >/dev/null && ldid -S $APP/SRB2MEM || echo "ldid not found: sign with your cert / AltStore / Sideloadly"
(cd $BUILD && rm -f SRB2MEM.ipa && zip -qr SRB2MEM.ipa Payload)
echo "Built $BUILD/SRB2MEM.ipa"
