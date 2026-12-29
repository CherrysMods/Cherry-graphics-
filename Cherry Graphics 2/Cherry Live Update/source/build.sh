#!/bin/bash
# Builds WinPixEventRuntime.dll. Needs g++-mingw-w64-x86-64, and MinHook 1.3.3 unpacked here as minhook-1.3.3.
set -e; cd "$(dirname "$0")"; M=minhook-1.3.3
for f in buffer hook trampoline hde/hde64; do x86_64-w64-mingw32-gcc -O2 -I$M/include -c $M/src/$f.c -o /tmp/$(basename $f).o; done
x86_64-w64-mingw32-g++-posix -O2 -std=c++17 -Wall -Wno-cast-function-type -I$M/include -shared -static -s CherryLive.cpp /tmp/{buffer,hook,trampoline,hde64}.o -o WinPixEventRuntime.dll -ldxguid -luuid -Wl,--no-insert-timestamp,--dynamicbase,--nxcompat,--high-entropy-va
