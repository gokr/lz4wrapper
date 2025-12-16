# Package

version       = "0.1.0"
author        = "Göran Krampe"
description   = "LZ4 compression library wrapper using Futhark"
license       = "MIT"
srcDir        = "src"
skipDirs      = @["examples", "tests"]

# Dependencies

requires "nim >= 2.0.0"
requires "futhark >= 0.13.0"

# Tasks

task test, "Run all tests":
  exec "nim c -r tests/test_basic.nim"

task examples, "Build and run all examples":
  echo "=== Low-Level API Example ==="
  exec "nim c -r examples/simple_compress.nim"
  echo ""
  echo "=== High-Level API Example ==="
  exec "nim c -r examples/highlevel_compress.nim"
