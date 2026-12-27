#!/bin/bash
set -eu
base=https://huggingface.co/Qwen/Qwen3-VL-2B-Instruct-GGUF/resolve/52d6c8ffea26cc873ac5ad116f8631268d7eb503
root="$PWD/.build/inference"
mkdir -p "$root"
if [ "$1" = fetch ]; then
    /usr/bin/python3 -m pip install --target .build/chemistry --only-binary=:all: --no-compile --disable-pip-version-check 'rdkit==2024.9.6' 'numpy==1.26.4' 'pillow==11.3.0'
    curl -fsSL --retry 2 "$base/Qwen3VL-2B-Instruct-Q4_K_M.gguf" -o "$root/vision.gguf"
    curl -fsSL --retry 2 "$base/mmproj-Qwen3VL-2B-Instruct-Q8_0.gguf" -o "$root/projector.gguf"
else
    chemistry="$1/Resources/Chemistry"
    if [ -d .build/chemistry/rdkit ]; then
        mkdir -p "$chemistry"
        if [ ! -f "$chemistry/.ready-2024.9.6" ]; then
            cp -cR .build/chemistry/. "$chemistry/" || cp -R .build/chemistry/. "$chemistry/"
            touch "$chemistry/.ready-2024.9.6"
        fi
        cp Engines/conformers.py "$chemistry/"
    fi
fi
if [ -f "$root/vision.gguf" ] && [ -f "$root/projector.gguf" ]; then
    echo "089d75c52f4b7ffc56ba998ffc50aae89fcafc755f9e7208aacca281dca6c2ae  $root/vision.gguf" | shasum -a 256 -c -
    echo "f9a68fabba69c3b81e153367b2c7521030b0fa8bb0de400c9599c8e6725f9c82  $root/projector.gguf" | shasum -a 256 -c -
    if [ "$1" != fetch ]; then
        dest="$1/Resources/Inference"
        cp "$root/llama-b13725/llama-mtmd-cli" "$dest/"
        for f in vision.gguf projector.gguf; do
            cp -c "$root/$f" "$dest/" || cp "$root/$f" "$dest/"
        done
    fi
fi
if [ "$1" = fetch ]; then
    curl -fsSL --retry 2 https://huggingface.co/Qwen/Qwen3-4B-GGUF/resolve/bc640142c66e1fdd12af0bd68f40445458f3869b/Qwen3-4B-Q4_K_M.gguf -o "$root/advanced.gguf"
fi
if [ -f "$root/advanced.gguf" ]; then
    echo "7485fe6f11af29433bc51cab58009521f205840f5b4ae3a32fa7f92e8534fdf5  $root/advanced.gguf" | shasum -a 256 -c -
    if [ "$1" != fetch ]; then
        cp -c "$root/advanced.gguf" "$1/Resources/Inference/" || cp "$root/advanced.gguf" "$1/Resources/Inference/"
    fi
fi
