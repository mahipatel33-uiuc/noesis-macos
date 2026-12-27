#!/bin/bash
# Fetch explicitly with "bash inference.sh fetch". Normal packaging never uses the network.
set -eu
root="$PWD/.build/inference"
mkdir -p "$root"
verify() {
    echo "$2  $root/$1" | shasum -a 256 -c -
}
model=6a1a2eb6d15622bf3c96857206351ba97e1af16c30d7a74ee38970e434e9407e
runtime=eab1f1f48b82703186b7923bdcb185963711d57b358d46d7e3459476492e5fff
license=832dd9e00a68dd83b3c3fb9f5588dad7dcf337a0db50f7d9483f310cd292e92e
base=https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/91cad51170dc346986eccefdc2dd33a9da36ead9
if [ "$1" = fetch ]; then
    curl -fLsS --retry 2 https://github.com/ggml-org/llama.cpp/releases/download/b13725/llama-b13725-bin-macos-arm64.tar.gz -o "$root/runtime.tar.gz"
    curl -fLsS --retry 2 "$base/qwen2.5-1.5b-instruct-q4_k_m.gguf" -o "$root/tutor.gguf"
    curl -fLsS --retry 2 "$base/LICENSE" -o "$root/Qwen-LICENSE.txt"
fi
if [ ! -f "$root/tutor.gguf" ]; then
    echo "Optional offline model missing. Run bash inference.sh fetch for the local tutor."
    exit 0
fi
verify tutor.gguf "$model"
verify runtime.tar.gz "$runtime"
verify Qwen-LICENSE.txt "$license"
if [ "$1" = fetch ]; then exit 0; fi
dest="$1/Resources/Inference"
mkdir -p "$dest"
tar xzf "$root/runtime.tar.gz" -C "$root"
src="$root/llama-b13725"
cp "$src/LICENSE" "$dest/llama-LICENSE.txt"
cp "$root/Qwen-LICENSE.txt" "$dest/"
if [ ! -f "$dest/tutor.gguf" ] || ! cmp -s "$root/tutor.gguf" "$dest/tutor.gguf"; then
    cp -c "$root/tutor.gguf" "$dest/" || cp "$root/tutor.gguf" "$dest/"
fi
for f in "$src"/llama-completion "$src"/libllama-completion-impl.dylib "$src"/*.1.dylib; do
    cp -L "$f" "$dest/"
done
bash extras.sh "$1"
