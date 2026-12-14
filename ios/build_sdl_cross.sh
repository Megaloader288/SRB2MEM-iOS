#!/bin/bash
# Build SDL2 + SDL2_mixer (WAV + OGG via stb_vorbis) as static iOS libs WITHOUT Xcode/CMake-iOS.
# Env: SDK, LD64, ARCHS (default armv7), CROSS clang on PATH.  Output: ios/build/sdl2/{libSDL2.a,libSDL2_mixer.a}
set -euo pipefail
cd "$(dirname "$0")/.."
SDK=${SDK:?}; LD64=${LD64:?}; ARCHS=${ARCHS:-armv7}; MIN=9.0
D=ios/deps; OUT=ios/build/sdl2; mkdir -p $OUT
S=$D/SDL; M=$D/SDL2_mixer
for A in $ARCHS; do
  CF="-target $A-apple-ios$MIN -isysroot $SDK -O2 -w -fobjc-arc \
      -I$S/include -I$S/src -DUSING_GENERATED_CONFIG_H -DSDL_STATIC_LIB"
  # SDL ships SDL_config_iphoneos.h; SDL_config.h picks it via __IPHONEOS__
  O=ios/build/obj-sdl-$A; rm -rf $O; mkdir -p $O
  SRC=$(find $S/src -maxdepth 1 -name '*.c'
        for d in atomic cpuinfo dynapi events file haptic/dummy joystick joystick/iphoneos joystick/virtual joystick/steam \
                 libm locale locale/unix misc/dummy misc/ios power power/uikit render render/software render/opengles render/opengles2 \
                 render/metal sensor sensor/coremotion stdlib thread thread/pthread timer timer/unix \
                 video video/dummy video/uikit audio audio/coreaudio audio/dummy filesystem/cocoa loadso/dlopen; do
          find $S/src/$d -maxdepth 1 \( -name '*.c' -o -name '*.m' \) 2>/dev/null
        done)
  # drop things that don't belong on iOS
  SRC=$(echo "$SRC" | grep -v -e 'SDL_dynapi.c' -e '/joystick/hidapi' -e 'SDL_cocoa' -e '/render/direct3d' || true)
  for f in $SRC; do
    n=$(echo "$f" | tr '/' '_'); xt=${f##*.}
    if [ $xt = m ]; then clang $CF -x objective-c -c $f -o $O/$n.o 2>>$O/err.log || echo "skip $f";
    else clang $CF -c $f -o $O/$n.o 2>>$O/err.log || echo "skip $f"; fi
  done
  llvm-ar rcs $OUT/libSDL2-$A.a $O/*.o
  # --- SDL2_mixer: WAV + OGG(stb_vorbis) only ---
  MO=ios/build/obj-mix-$A; rm -rf $MO; mkdir -p $MO
  MF="-target $A-apple-ios$MIN -isysroot $SDK -O2 -w -I$S/include -I$M/include -I$M/src -I$M/src/codecs \
      -DMUSIC_WAV -DMUSIC_OGG -DOGG_USE_STB -DMUSIC_MOD_XMP=0"
  for f in $M/src/*.c $M/src/codecs/music_wav.c $M/src/codecs/music_ogg_stb.c $M/src/codecs/load_*.c; do
    [ -f $f ] || continue
    clang $MF -c $f -o $MO/$(basename $f).o 2>>$MO/err.log || echo "skip $f"
  done
  llvm-ar rcs $OUT/libSDL2_mixer-$A.a $MO/*.o
done
lipo -create $OUT/libSDL2-*.a -output $OUT/libSDL2.a
lipo -create $OUT/libSDL2_mixer-*.a -output $OUT/libSDL2_mixer.a
ls -la $OUT
