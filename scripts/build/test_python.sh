#!/usr/bin/env bash
# Test both sdists with one compiler and an isolated Python environment.
set -euo pipefail

python=$1
compiler=$2
work=$(mktemp -d)
trap 'rm -rf "$work" dist build' EXIT
rm -rf dist build

"$python" -m venv "$work/venv"
if [[ $RUNNER_OS == Windows ]]; then
    python="$work/venv/Scripts/python.exe"
else
    python="$work/venv/bin/python"
    export CC="$compiler"
fi

export PIP_NO_CACHE_DIR=1
"$python" -m pip install --upgrade setuptools wheel
"$python" setup.py sdist
"$python" -m pip install dist/[Gg]722-*.gz
if [[ $RUNNER_OS != Windows ]]; then
    ./scripts/do-test.sh "$python test.py"
fi
"$python" -m unittest discover -s tests -p test_decode.py

LIBG722_PACKAGE_VARIANT=numpy-addon "$python" setup.py sdist
"$python" -m pip install --find-links dist dist/*numpy*.gz
if [[ $RUNNER_OS != Windows ]]; then
    ./scripts/do-test.sh "$python test.py"
fi
"$python" -m unittest discover -s tests -p 'test_*.py'
"$python" -c 'from G722 import G722; from numpy import ndarray; assert isinstance(G722(8000, 64000, True).decode(b"0123"), ndarray)'
