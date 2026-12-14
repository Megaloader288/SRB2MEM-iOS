# SRB2MEM for iOS (9.3 SDK)

Same engine/SDL2 backend as the Android port. Differences: `ios/ios_paths.m` (Documents/bundle paths),
`__IPHONEOS__` branches in `sdl/i_main.c` and `sdl2/i_video.c`, and `ios/build_ios.sh` instead of Gradle/NDK.

1. Put the game data in `gamedata/` (srb2.wad, zones.dta, soar.dta, drill.dta, music.dta, rings.wpn, sonic/tails/knux.plr).
   They get bundled into the .app. Alternatively drop them in the app's Documents folder (file sharing is on).
2. Fetch + build SDL2 / SDL2_mixer static libs for iphoneos (commands in the script header).
3. `SDK=/path/to/iPhoneOS9.3.sdk ./ios/build_ios.sh` -> `ios/build/SRB2MEM.ipa`
4. Sign/install with ldid + your cert, AltStore, Sideloadly, or TrollStore-style tools.

Toolchain (legacy armv7): GitHub Actions on Ubuntu with clang + cctools-port ld64 + the 9.3 SDK (see .github/workflows/ios-legacy.yml). No Xcode/Mac needed.
Untested: written without access to a Mac/iOS toolchain, expect a round of compile fixes on first build.
