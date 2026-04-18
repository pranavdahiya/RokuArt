# RokuArt - Photo Slideshow Channel

A Roku SceneGraph channel that displays art and photographs as a full-screen slideshow. Supports loading images from a USB drive or a URL-based JSON feed, with crossfade transitions, shuffle mode, and configurable slide timing.

---

## Features

- **Two image sources**: USB drive (auto-scanned) or URL JSON feed
- **Crossfade transitions** between slides (0.8s linear fade)
- **Shuffle mode** with Fisher-Yates randomization
- **Configurable slide duration**: 3s / 5s / 10s
- **Remote controls**: skip, pause/resume, back to home screen

---

## Remote Control Keys

| Key | Action |
|-----|--------|
| Right / OK | Next slide |
| Left | Previous slide |
| Play/Pause | Pause / resume auto-advance |
| Up | Cycle slide duration (3s → 5s → 10s → 3s) |
| Down | Toggle shuffle on/off |
| * (Star) | Toggle shuffle (on Home Screen) |
| Back | Return to Home Screen |

---

## Sideloading the Channel

### 1. Enable Developer Mode on your Roku

1. On your Roku, go to **Settings → System → Advanced system settings → Developer mode**
2. Enable developer mode and note the password you set
3. Your Roku's IP address is shown at **Settings → Network → About**

### 2. Package the app

```bash
cd /path/to/RokuArt

# Generate placeholder images if not already done
python3 generate_images.py

# Zip the channel (must zip from inside the directory)
zip -r ../RokuArt.zip . -x "*.DS_Store" -x "__MACOSX/*" -x "server/*" -x "generate_images.py" -x "README.md"
```

### 3. Upload via Roku Developer Dashboard

1. Open a browser and navigate to `http://<roku-ip>` (e.g., `http://192.168.1.50`)
2. Log in with username `rokudev` and the password you set
3. Click **Upload** under "Install application"
4. Select the `RokuArt.zip` file
5. The channel will install and launch automatically

---

## Docker Image Server

The `server/` directory contains a Flask-based HTTP server that serves images from a local folder as a JSON feed the Roku app can consume.

### Quick Start

```bash
cd server

# Place your images in server/photos/
cp /path/to/your/photos/*.jpg photos/

# Start the server (replace with your machine's LAN IP)
HOST_IP=$(hostname -I | awk '{print $1}') docker compose up
```

The server runs at `http://<your-ip>:8080`.

### Endpoints

| Endpoint | Description |
|----------|-------------|
| `GET /` | Status page showing image count |
| `GET /images.json` | JSON feed of all image URLs (re-scans on every request) |
| `GET /img/<filename>` | Serve a specific image |

### JSON Feed Format

```json
{
  "images": [
    "http://192.168.1.100:8080/img/photo1.jpg",
    "http://192.168.1.100:8080/img/photo2.jpg"
  ]
}
```

### Using with the Roku App

1. Start the Docker server
2. Launch RokuArt on your Roku
3. Select **"Load from URL"**
4. Enter: `http://<your-computer-ip>:8080/images.json`
5. Press OK — the slideshow begins

### Adding/Removing Images at Runtime

Just copy or delete files from the `server/photos/` folder. The `/images.json` endpoint re-scans the directory on every request, so changes are picked up immediately without restarting the server.

### Supported Image Formats

`.jpg`, `.jpeg`, `.png`, `.gif`, `.webp`

---

## File Structure

```
RokuArt/
├── manifest                     # Roku app metadata
├── source/
│   └── main.brs                 # Entry point
├── components/
│   ├── MainScene.xml/.brs       # Root scene, manages screen navigation
│   ├── HomeScreen.xml/.brs      # Source picker UI
│   ├── UrlFetchTask.xml/.brs    # Background Task for HTTP requests
│   └── SlideshowView.xml/.brs  # Full-screen slideshow with crossfade
├── images/
│   ├── Icon_HD.png              # 336x189 channel icon
│   ├── Icon_SD.png              # 214x144 channel icon
│   └── splash_hd.jpg            # 1920x1080 splash screen
├── server/
│   ├── app.py                   # Flask image server
│   ├── requirements.txt
│   ├── Dockerfile
│   ├── docker-compose.yml
│   └── photos/                  # Put your images here
└── generate_images.py           # Script to regenerate placeholder images
```

---

## USB Drive Usage

1. Format USB drive as FAT32 or exFAT
2. Copy `.jpg`, `.jpeg`, `.png`, or `.gif` files to the drive (subdirectories supported)
3. Plug into Roku's USB port
4. Launch RokuArt and select **"Browse USB Drive"**

The app recursively scans `ext1:/` (and `ext2:/` if present) for image files.

---

## Troubleshooting

**"No images found on USB drive"**
- Ensure the drive is FAT32/exFAT formatted
- Try reconnecting the drive before launching the app
- Only `.jpg`, `.jpeg`, `.png`, `.gif` files are detected

**"Could not fetch URL"**
- Verify the Roku and your computer are on the same network
- Check that the Docker server is running
- Ensure no firewall blocks port 8080
- Try pinging the server IP from another device

**Channel won't install**
- Ensure developer mode is enabled on the Roku
- The zip must be created from inside the RokuArt directory (not from the parent)
- Check that `manifest` is at the root of the zip (not inside a subdirectory)
