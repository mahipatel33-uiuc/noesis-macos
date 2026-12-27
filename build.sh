#!/bin/bash
set -eu
export CLANG_MODULE_CACHE_PATH="$PWD/.build/modules"
configuration="${CONFIGURATION:-debug}"
swift build --disable-sandbox -c "$configuration"
app=NOESIS.app/Contents
mkdir -p "$app/MacOS" "$app/Resources"
cp ".build/$configuration/Noesis" "$app/MacOS/"
cp Sources/Noesis/shore.png "$app/Resources/"
swift Icon.swift
cp .build/NOESIS.icns "$app/Resources/"
cp Info.plist "$app/"
bash inference.sh "$app"
bash widget.sh "$app"
codesign --force --sign - NOESIS.app
