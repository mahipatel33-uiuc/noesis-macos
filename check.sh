#!/bin/bash
set -eu
export CLANG_MODULE_CACHE_PATH="$PWD/.build/modules"
bash build.sh
if [ -x NOESIS.app/Contents/Resources/Inference/llama-completion ]; then
    export NOESIS_MODEL_TEST="$PWD/NOESIS.app/Contents/Resources/Inference"
    export NOESIS_MARKING_TEST="$NOESIS_MODEL_TEST"
fi
if [ -x NOESIS.app/Contents/Resources/Inference/llama-mtmd-cli ]; then
    export NOESIS_FIGURE_TEST="$PWD/NOESIS.app/Contents/Resources/Inference"
fi
if [ -f NOESIS.app/Contents/Resources/Chemistry/conformers.py ]; then
    export NOESIS_CHEM_TEST="$PWD/NOESIS.app/Contents/Resources/Chemistry"
fi
# Keep offline model checks serial to avoid loading multiple large models at once.
swift test --disable-sandbox --no-parallel
codesign --verify --deep --strict NOESIS.app
