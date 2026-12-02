#!/bin/sh
set -e

FW_NAME=spatialite
FW_ID=spatialite
OUT=build/frameworks

make_framework() {
    ARCH_DIR=$1   # arm64-ios or arm64-sim
    SDKNAME=$2    # iphoneos or iphonesimulator
    TARGET=$3     # same value as IOS_TARGET in the Makefile

    SDK=$(xcrun --sdk "$SDKNAME" --show-sdk-path)
    LIB=build/$ARCH_DIR/lib
    FW=$OUT/$ARCH_DIR/$FW_NAME.framework
    mkdir -p "$FW"

    # every static library except mod_spatialite.a, which is force-loaded below
    LIBS=""
    for f in "$LIB"/*.a; do
        [ "$(basename "$f")" = mod_spatialite.a ] || LIBS="$LIBS $f"
    done

    xcrun --sdk "$SDKNAME" clang++ -dynamiclib \
        -target "$TARGET" -isysroot "$SDK" \
        -install_name "@rpath/$FW_NAME.framework/$FW_NAME" \
        -Wl,-force_load,"$LIB/mod_spatialite.a" \
        $LIBS \
        -liconv -lz -lc++ \
        -Wl,-exported_symbol,_sqlite3_modspatialite_init \
        -o "$FW/$FW_NAME"

    cat > "$FW/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleExecutable</key><string>$FW_NAME</string>
  <key>CFBundleIdentifier</key><string>$FW_ID</string>
  <key>CFBundleName</key><string>$FW_NAME</string>
  <key>CFBundlePackageType</key><string>FMWK</string>
  <key>CFBundleShortVersionString</key><string>5.1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>MinimumOSVersion</key><string>17.0</string>
</dict></plist>
EOF
}

make_framework arm64-ios iphoneos arm64-apple-ios17.0
make_framework arm64-sim iphonesimulator arm64-apple-ios17.0-simulator

xcodebuild -create-xcframework \
    -framework "$OUT/arm64-ios/$FW_NAME.framework" \
    -framework "$OUT/arm64-sim/$FW_NAME.framework" \
    -output LibSpatialite.xcframework
