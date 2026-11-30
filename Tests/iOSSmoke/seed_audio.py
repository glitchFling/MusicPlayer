import argparse
import json
from pathlib import Path
import wave


def seed_library(container: Path, relocated: bool = False) -> None:
    if not container.is_dir():
        raise ValueError("Expected an existing simulator app data container.")
    library = container / "Library" / "Application Support" / "Songs"
    library.mkdir(parents=True, exist_ok=True)
    manifest = library / "manifest.json"
    if manifest.exists():
        raise FileExistsError("The smoke test requires a fresh simulator app container.")

    song_id = "00000000-0000-0000-0000-000000000001"
    song_file = library / f"{song_id}.wav"
    stored_url = song_file
    if relocated:
        stored_url = container / "previous-container" / "Songs" / song_file.name
    with wave.open(str(song_file), "wb") as audio:
        audio.setnchannels(1)
        audio.setsampwidth(2)
        audio.setframerate(8_000)
        audio.writeframes(b"\x00\x00" * 8_000)

    manifest.write_text(json.dumps([{
        "id": str(song_id),
        "title": "Smoke Test Audio",
        "fileURL": stored_url.as_uri(),
        "dateAdded": 0,
    }]), encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Seed a fresh iOS simulator music library.")
    parser.add_argument("container", type=Path)
    parser.add_argument("--relocated", action="store_true")
    args = parser.parse_args()
    seed_library(args.container.resolve(), args.relocated)
