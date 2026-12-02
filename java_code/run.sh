#!/usr/bin/env sh
# Build and run the Java counterpart (needs JDK 21+).
set -e
cd "$(dirname "$0")"
rm -rf out && javac -d out $(find src -name '*.java')
java -ea -cp out pharmacy.JavaChecks
java -cp out pharmacy.JavaWorkarounds
java -cp out pharmacy.Benchmark
