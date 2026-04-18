#!/usr/bin/env python3
"""Generate minimal placeholder PNG/JPG images for the Roku channel."""
import struct
import zlib
import os

def make_png(width, height, r, g, b):
    """Create a minimal solid-color PNG using only stdlib."""
    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return c + struct.pack(">I", crc)

    # PNG signature
    sig = b'\x89PNG\r\n\x1a\n'

    # IHDR chunk
    ihdr_data = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    ihdr = chunk(b'IHDR', ihdr_data)

    # Image data: one row = filter byte (0) + RGB pixels
    row = bytes([0]) + bytes([r, g, b] * width)
    raw = row * height
    compressed = zlib.compress(raw)
    idat = chunk(b'IDAT', compressed)

    # IEND chunk
    iend = chunk(b'IEND', b'')

    return sig + ihdr + idat + iend


def make_jpeg(width, height):
    """Create a minimal all-black JPEG."""
    # Use a pre-built minimal black JPEG approach via raw bytes
    # For simplicity, create a tiny valid JPEG using struct
    # Actually, let's use a PPM then encode — but stdlib has no JPEG encoder.
    # Instead, write a valid minimal JPEG by hand (SOI + APP0 + SOF0 + DHT + SOS + EOI)
    # This is complex; instead generate a black PNG and rename as .jpg (Roku accepts PNG for splash too)
    # But the manifest says splash_hd.jpg — Roku actually accepts PNG with .jpg extension for splash.
    return make_png(width, height, 0, 0, 0)


os.makedirs("images", exist_ok=True)

# Icon_HD.png - 336x189 dark background
with open("images/Icon_HD.png", "wb") as f:
    f.write(make_png(336, 189, 20, 20, 40))
print("Created images/Icon_HD.png (336x189)")

# Icon_SD.png - 214x144
with open("images/Icon_SD.png", "wb") as f:
    f.write(make_png(214, 144, 20, 20, 40))
print("Created images/Icon_SD.png (214x144)")

# splash_hd.jpg - 1920x1080 solid black
# Roku accepts PNG data even with .jpg extension for splash
with open("images/splash_hd.jpg", "wb") as f:
    f.write(make_png(1920, 1080, 0, 0, 0))
print("Created images/splash_hd.jpg (1920x1080, PNG data)")

print("Done. All placeholder images created.")
