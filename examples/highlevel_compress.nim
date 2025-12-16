## High-level LZ4 Compression/Decompression Example
##
## This demonstrates the idiomatic, high-level Nim API for LZ4 compression.
## Compare this to simple_compress.nim to see the difference!

import ../src/lz4

proc main() =
  echo "=== High-Level LZ4 API Example ==="
  echo ""

  # Test data
  let original = "Hello, LZ4 compression! This is a test string that should compress well. " &
                "LZ4 is a very fast compression algorithm that provides excellent compression ratios."
  echo "Original data:"
  echo "  Text: \"", original, "\""
  echo "  Size: ", original.len, " bytes"
  echo ""

  # Compress using high-level API - clean and simple!
  echo "Compressing (fast algorithm)..."
  let compressed = compress(original)
  echo "  Compressed size: ", compressed.len, " bytes"
  echo "  Compression ratio: ", (compressed.len.float / original.len.float) * 100, "%"
  echo ""

  # Decompress - also simple!
  echo "Decompressing..."
  let decompressed = decompress(compressed, original)
  echo "  Decompressed size: ", decompressed.len, " bytes"
  echo "  Match: ", decompressed == original
  echo ""

  # High-compression variant - just as easy!
  echo "Compressing with high-compression variant (level 12)..."
  let compressedHC = compressHC(original, compressionLevel = 12)
  echo "  Compressed size: ", compressedHC.len, " bytes"
  echo "  Compression ratio: ", (compressedHC.len.float / original.len.float) * 100, "%"
  echo ""

  # Verify decompression
  let decompressedHC = decompress(compressedHC, original)
  echo "  Decompression successful: ", decompressedHC == original
  echo ""

  # Binary data compression
  echo "Binary data compression example:"
  var binaryData = newSeq[byte](1000)
  for i in 0..<binaryData.len:
    binaryData[i] = byte(i mod 16)

  let binaryCompressed = compress(binaryData)
  echo "  Original size: ", binaryData.len, " bytes"
  echo "  Compressed size: ", binaryCompressed.len, " bytes"

  let binaryDecompressed = decompress(binaryCompressed, binaryData.len)
  echo "  Decompressed size: ", binaryDecompressed.len, " bytes"
  echo "  Match: ", binaryDecompressed == binaryData
  echo ""

  # compressString/decompressString convenience functions
  echo "String compression convenience functions:"
  let (compressedStrData, originalSize) = compressString(original)
  echo "  Compressed string data: ", compressedStrData.len, " bytes"
  echo "  Original size stored: ", originalSize, " bytes"

  let decompressedStr = decompressString(compressedStrData, originalSize)
  echo "  Decompression match: ", decompressedStr == original
  echo ""

  # High-compression with string convenience
  echo "High-compression with string convenience:"
  let (compressedStrHC, originalSizeHC) = compressStringHC(original, compressionLevel = 12)
  echo "  High-compression size: ", compressedStrHC.len, " bytes"

  let decompressedStrHC = decompressString(compressedStrHC, originalSizeHC)
  echo "  Decompression match: ", decompressedStrHC == original
  echo ""

  # Round-trip multiple strings
  echo "Multiple string round-trip example:"
  let strings = @[
    "Short string",
    "Medium length string with more content",
    "This is a much longer string that contains repeated patterns " &
    "and should compress quite well. " &
    "The quick brown fox jumps over the lazy dog. "
  ]

  var totalOriginal = 0
  var totalCompressed = 0

  for s in strings:
    let comp = compress(s)
    let decomp = decompress(comp, s.len)

    totalOriginal += s.len
    totalCompressed += comp.len

    echo "  \"", s[0..min(20, s.len-1)], "\": ", s.len, " -> ", comp.len, " bytes (saved ", s.len - comp.len, " bytes)"

  echo ""
  echo "Total: ", totalOriginal, " -> ", totalCompressed, " bytes (", (totalCompressed.float / totalOriginal.float) * 100, "% of original)"

when isMainModule:
  main()
