"""Turns raw_gifs/finished_level.gif into the picture shown after a level: rounded corners, four frames per row."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageSequence

ROOT, SIZE, COLUMNS = Path(__file__).resolve().parent.parent, 560, 4
gif = Image.open(ROOT / "raw_gifs" / "finished_level.gif")
frames = [f.convert("RGB").resize((SIZE, SIZE), Image.LANCZOS) for f in ImageSequence.Iterator(gif)]
corners = Image.new("L", (SIZE * 4, SIZE * 4))
ImageDraw.Draw(corners).rounded_rectangle((0, 0, SIZE * 4 - 1, SIZE * 4 - 1), 48 * 4, fill=255)
corners = corners.resize((SIZE, SIZE), Image.LANCZOS)
sheet = Image.new("RGBA", (SIZE * COLUMNS, SIZE * -(-len(frames) // COLUMNS)))
for i, frame in enumerate(frames):
    frame.putalpha(corners)
    sheet.paste(frame, (i % COLUMNS * SIZE, i // COLUMNS * SIZE))
(ROOT / "assets" / "ui").mkdir(exist_ok=True)
sheet.save(ROOT / "assets" / "ui" / "hug.png")
print(len(frames), "frames", sheet.size, "ms per frame", gif.info.get("duration"))
