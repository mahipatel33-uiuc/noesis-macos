#!/bin/bash
set -eu
qa=.build/NoesisQA.app
mkdir -p "$qa/Contents/MacOS" "$qa/Contents/Resources"
cp .build/debug/Noesis "$qa/Contents/MacOS/"
cp Sources/Noesis/shore.png "$qa/Contents/Resources/"
cp NOESIS.app/Contents/Info.plist "$qa/Contents/"
plutil -replace CFBundleIdentifier -string local.noesis.sandboxcheck "$qa/Contents/Info.plist"
plutil -replace CFBundleName -string NoesisQA "$qa/Contents/Info.plist"
plutil -remove CFBundleURLTypes "$qa/Contents/Info.plist"
bash inference.sh "$qa/Contents"
codesign --force --sign - "$qa"
