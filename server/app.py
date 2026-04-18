import os
import mimetypes
from flask import Flask, jsonify, send_from_directory, abort

app = Flask(__name__)

IMAGE_DIR = "/images"
SUPPORTED_EXTENSIONS = {".jpg", ".jpeg", ".png", ".gif", ".webp"}
HOST_IP = os.environ.get("HOST_IP", "localhost")
PORT = int(os.environ.get("PORT", "8080"))


def get_image_files():
    """Scan IMAGE_DIR and return sorted list of image filenames."""
    try:
        files = sorted(
            f for f in os.listdir(IMAGE_DIR)
            if os.path.isfile(os.path.join(IMAGE_DIR, f))
            and os.path.splitext(f.lower())[1] in SUPPORTED_EXTENSIONS
        )
    except FileNotFoundError:
        files = []
    return files


@app.route("/images.json")
def images_json():
    """Return JSON feed of all images — re-scans directory on every request."""
    files = get_image_files()
    urls = [f"http://{HOST_IP}:{PORT}/img/{f}" for f in files]
    return jsonify({"images": urls})


@app.route("/img/<path:filename>")
def serve_image(filename):
    """Serve an image file from IMAGE_DIR."""
    filepath = os.path.join(IMAGE_DIR, filename)
    if not os.path.isfile(filepath):
        abort(404)
    mime_type, _ = mimetypes.guess_type(filename)
    return send_from_directory(IMAGE_DIR, filename, mimetype=mime_type)


@app.route("/")
def index():
    files = get_image_files()
    return (
        f"<h1>RokuArt Image Server</h1>"
        f"<p>Serving {len(files)} images from {IMAGE_DIR}</p>"
        f"<p>JSON feed: <a href='/images.json'>http://{HOST_IP}:{PORT}/images.json</a></p>"
    )


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=PORT)
