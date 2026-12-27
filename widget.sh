#!/bin/bash
set -eu
plugin="$1/PlugIns/QuickStudy.appex"
mkdir -p "$plugin/Contents/MacOS"
cp Widget/Info.plist "$plugin/Contents/"
swiftc -target "$(uname -m)-apple-macosx14.0" -application-extension -parse-as-library Widget/QuickStudy.swift -o "$plugin/Contents/MacOS/QuickStudy"
codesign --force --sign - --entitlements Widget/Widget.entitlements "$plugin"
