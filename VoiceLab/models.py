"""Download only the two voice assets and check the bytes used in this project."""
import hashlib
import urllib.request
from pathlib import Path

BASE = Path(__file__).resolve().parent
RELEASE = "https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0/"
MODELS = {
    "kokoro-v1.0.int8.onnx": "6e742170d309016e5891a994e1ce1559c702a2ccd0075e67ef7157974f6406cb",
    "voices-v1.0.bin": "bca610b8308e8d99f32e6fe4197e7ec01679264efed0cac9140fe9c29f1fbf7d",
}


def verify(path, digest):
    with path.open("rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != digest:
            raise ValueError(f"SHA-256 mismatch for {path.name}")


if __name__ == "__main__":
    for name, digest in MODELS.items():
        file = BASE / name
        if not file.exists():
            download = file.with_suffix(".partial")
            urllib.request.urlretrieve(RELEASE + name, download)
            verify(download, digest)
            download.replace(file)
        verify(file, digest)
        print(f"Verified {file.name}")
