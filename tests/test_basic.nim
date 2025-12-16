## Basic tests for lz4wrapper
##
## Run with: nim c -r tests/test_basic.nim

import ../src/lz4wrapper
import ../src/lz4
import unittest

suite "Helper functions":
  test "compressBound returns positive value":
    let bound = compressBound(1000)
    check bound > 1000  # Should be larger than input

  test "compressBound scales with input size":
    let bound1 = compressBound(100)
    let bound2 = compressBound(1000)
    check bound2 > bound1

  test "isError detects errors":
    check isError(-1) == true
    check isError(0) == false
    check isError(100) == false

  test "isError with typical error values":
    check isError(-10) == true
    check isError(-100) == true
    check isError(-1000) == true

suite "Low-level compression/decompression":
  test "compress and decompress string":
    let original = "Hello, LZ4 compression!"
    var compressed = newSeq[byte](compressBound(original.len))

    let compressedSize = compress(original.toOpenArrayByte(0, original.high),
                                 compressed)
    check compressedSize > 0

    compressed.setLen(compressedSize)
    var decompressed = newSeq[byte](original.len)
    let decompressedSize = decompress(compressed, decompressed)

    check decompressedSize == original.len
    let decompressedStr = cast[string](decompressed)
    check decompressedStr == original

  test "compress empty data":
    let original = ""
    var compressed = newSeq[byte](compressBound(original.len))

    let compressedSize = compress(original.toOpenArrayByte(0, original.high),
                                 compressed)

    # Empty data should compress to 0 or minimal size
    check compressedSize >= 0

    if compressedSize > 0:
      compressed.setLen(compressedSize)
      var decompressed = newSeq[byte](original.len)
      let decompressedSize = decompress(compressed, decompressed)
      check decompressedSize == 0

  test "high compression with different levels":
    let original = "This is a test string that should compress well. " &
                  "It has repeated patterns and is somewhat longer."
    var compressed3 = newSeq[byte](compressBound(original.len))
    var compressed9 = newSeq[byte](compressBound(original.len))
    var compressed12 = newSeq[byte](compressBound(original.len))

    let size3 = compressHC(original.toOpenArrayByte(0, original.high), compressed3, 3)
    let size9 = compressHC(original.toOpenArrayByte(0, original.high), compressed9, 9)
    let size12 = compressHC(original.toOpenArrayByte(0, original.high), compressed12, 12)

    check size3 > 0
    check size9 > 0
    check size12 > 0

    # All should produce valid compressed data
    # Note: Short strings might not compress (overhead can make them larger)
    # The key is that they can be decompressed correctly

    # Test round-trip decompression by recompressing and decompressing
    # (since we can't easily get openArray from part of a seq[byte])
    let compressedData3 = compressHC(original, 3)
    let compressedData9 = compressHC(original, 9)
    let compressedData12 = compressHC(original, 12)

    let decompressed3 = decompress(compressedData3, original.len)
    check decompressed3.len == original.len
    let decompressed9 = decompress(compressedData9, original.len)
    check decompressed9.len == original.len
    let decompressed12 = decompress(compressedData12, original.len)
    check decompressed12.len == original.len

    # All should match original
    check cast[string](decompressed3) == original
    check cast[string](decompressed9) == original
    check cast[string](decompressed12) == original

    # Higher levels should generally work better, but not guaranteed for small strings
    # For this specific string, level 12 should be at least as good as level 3
    check compressedData12.len <= compressedData3.len

  test "compress binary data":
    var original = newSeq[byte](1000)
    for i in 0..<original.len:
      original[i] = byte(i mod 16)  # Repeating pattern

    var compressed = newSeq[byte](compressBound(original.len))
    let compressedSize = compress(original, compressed)
    check compressedSize > 0

    compressed.setLen(compressedSize)
    var decompressed = newSeq[byte](original.len)
    let decompressedSize = decompress(compressed, decompressed)

    check decompressedSize == original.len
    check decompressed == original

  test "error handling - decompress corrupted data":
    var compressed = newSeq[byte](100)
    # Fill with garbage data (not valid LZ4)
    for i in 0..<compressed.len:
      compressed[i] = byte(i mod 256)

    var decompressed = newSeq[byte](1000)
    let result = decompress(compressed, decompressed)

    # Should return an error
    check isError(result)

suite "High-level compression/decompression":
  test "compress and decompress string (high-level)":
    let original = "Hello, LZ4 high-level API! This is a longer string that " &
                  "should actually compress because it has some repetition and " &
                  "repeated patterns that help the compression algorithm work better. " &
                  "The quick brown fox jumps over the lazy dog multiple times. " &
                  "Compression works best with longer strings that have patterns."
    let compressed = compress(original)
    let decompressed = decompress(compressed, original)

    check decompressed == original
    # With longer strings that have patterns, we should see compression
    # Note: LZ4 has ~13 byte overhead, so string needs to be significantly larger
    if original.len > 100:
      # Allow for some overhead, but should generally compress
      let savings = original.len - compressed.len
      check savings > 0 or abs(savings) < 10  # Either compresses or very close

  test "compressString and decompressString":
    let original = "Test string for convenience functions"
    let (compressed, size) = compressString(original)
    let decompressed = decompressString(compressed, size)

    check decompressed == original
    check size == original.len

  test "compressStringHC and decompressString":
    let original = "Test string with high compression"
    let (compressed, size) = compressStringHC(original, compressionLevel = 12)
    let decompressed = decompressString(compressed, size)

    check decompressed == original
    check size == original.len

  test "compress and decompress binary data":
    var original = newSeq[byte](500)
    for i in 0..<original.len:
      original[i] = byte(i mod 32)

    let compressed = compress(original)
    let decompressed = decompress(compressed, original.len)

    check decompressed == original

  test "compress empty string":
    let original = ""
    let compressed = compress(original)
    let decompressed = decompress(compressed, original)

    check decompressed == original

  test "error handling - decompress with wrong size":
    let original = "Test data"
    let compressed = compress(original)

    # Try to decompress with incorrect size
    expect LZ4SizeError:
      discard decompress(compressed, original.len + 10)

  test "compressHC produces smaller output than standard":
    let original = "This is a much longer string with lots of repeated patterns. " &
                  "The quick brown fox jumps over the lazy dog. " &
                  "LZ4 provides excellent compression for text data. " &
                  "Repeated patterns help achieve better compression ratios."

    let compressed = compress(original)
    let compressedHC = compressHC(original, compressionLevel = 12)

    # High compression should be at least as good as standard
    check compressedHC.len <= compressed.len

  test "multiple compression levels":
    let original = "Test data for different compression levels"

    let compressed3 = compressHC(original, compressionLevel = 3)
    let compressed9 = compressHC(original, compressionLevel = 9)
    let compressed12 = compressHC(original, compressionLevel = 12)

    # All should decompress to original
    check decompress(compressed3, original) == original
    check decompress(compressed9, original) == original
    check decompress(compressed12, original) == original

    # Higher levels don't necessarily produce smaller output for small strings,
    # but they should work
    check compressed3.len > 0
    check compressed9.len > 0
    check compressed12.len > 0

  test "round-trip multiple strings":
    let strings = @[
      "Short",
      "Medium length string",
      "This is a much longer string that should compress well because it has repeating patterns"
    ]

    for s in strings:
      let compressed = compress(s)
      let decompressed = decompress(compressed, s)
      check decompressed == s

suite "Compression ratio tests":
  test "compressible data achieves good compression":
    # Text with patterns should compress well
    let original = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    let compressed = compress(original)

    # Should compress significantly
    check compressed.len < original.len div 2

  test "random data doesn't compress well":
    var original = newSeq[byte](100)
    # Fill with pseudo-random (non-compressible) data
    var seed = 12345
    for i in 0..<original.len:
      seed = (seed * 1103515245 + 12345) mod 2147483648
      original[i] = byte(seed mod 256)

    let compressed = compress(original)
    let decompressed = decompress(compressed, original.len)

    # Should still round-trip correctly
    check decompressed == original
    # But may not compress much (or at all) for random data

  test "empty data compression":
    let original: seq[byte] = @[]
    let compressed = compress(original)
    let decompressed = decompress(compressed, original.len)

    check decompressed == original
    check decompressed.len == 0

when isMainModule:
  echo "Running LZ4 wrapper tests..."
  echo ""
