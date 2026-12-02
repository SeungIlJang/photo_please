"""Create deterministic Google Play graphics from the app's shape language."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "store_assets"
OUT.mkdir(exist_ok=True)
FONT_REGULAR = Path("C:/Windows/Fonts/malgun.ttf")
FONT_BOLD = Path("C:/Windows/Fonts/malgunbd.ttf")


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONT_BOLD if bold else FONT_REGULAR), size)


def icon() -> None:
    scale = 4
    size = 512 * scale
    image = Image.new("RGB", (size, size), "#ff5722")
    draw = ImageDraw.Draw(image)
    white = "#ffffff"
    yellow = "#ffd33d"
    w = 28 * scale
    # Four crop-frame corners.
    for x, y, sx, sy in [
        (74, 78, 1, 1), (438, 78, -1, 1),
        (74, 434, 1, -1), (438, 434, -1, -1),
    ]:
        px, py = x * scale, y * scale
        draw.line([(px, py + sy * 67 * scale), (px, py), (px + sx * 68 * scale, py)], fill=white, width=w, joint="curve")
    # A simple person marker inside the frame.
    draw.ellipse((220 * scale, 221 * scale, 292 * scale, 293 * scale), fill=white)
    draw.rounded_rectangle((191 * scale, 287 * scale, 321 * scale, 391 * scale), radius=56 * scale, fill=white)
    # Camera flash motif.
    draw.polygon([(387 * scale, 122 * scale), (411 * scale, 130 * scale), (400 * scale, 175 * scale), (378 * scale, 168 * scale)], fill=yellow)
    draw.polygon([(429 * scale, 152 * scale), (448 * scale, 171 * scale), (415 * scale, 202 * scale), (396 * scale, 184 * scale)], fill=yellow)
    draw.polygon([(446 * scale, 207 * scale), (452 * scale, 233 * scale), (405 * scale, 243 * scale), (399 * scale, 218 * scale)], fill=yellow)
    image.resize((512, 512), Image.Resampling.LANCZOS).convert("RGBA").save(
        OUT / "play_icon_512.png", optimize=True
    )


def phone(draw: ImageDraw.ImageDraw, x: int, y: int, width: int, height: int, *, reference: bool) -> None:
    outer = (x, y, x + width, y + height)
    draw.rounded_rectangle(outer, radius=28, fill="#261b1a")
    inset = 12
    screen = (x + inset, y + 22, x + width - inset, y + height - 23)
    draw.rounded_rectangle(screen, radius=15, fill="#f5b77b" if reference else "#f9d7b0")
    sx0, sy0, sx1, sy1 = screen
    draw.ellipse((sx1 - 53, sy0 + 19, sx1 - 21, sy0 + 51), fill="#fff1c0")
    draw.polygon([(sx0, sy1 - 43), (sx0 + 52, sy0 + 67), (sx0 + 105, sy1 - 43)], fill="#648f82")
    draw.polygon([(sx0 + 66, sy1 - 43), (sx0 + 121, sy0 + 97), (sx1, sy1 - 43)], fill="#88aa91")
    draw.rectangle((sx0, sy1 - 43, sx1, sy1), fill="#c8b38f")
    if reference:
        draw.rounded_rectangle((sx0 + 65, sy0 + 92, sx0 + 121, sy1 - 32), radius=20, outline="#ffffff", width=5)
        draw.ellipse((sx0 + 78, sy0 + 72, sx0 + 108, sy0 + 102), outline="#ffffff", width=5)
    else:
        draw.ellipse((sx0 + 78, sy0 + 72, sx0 + 108, sy0 + 102), fill="#e6a27b")
        draw.polygon([(sx0 + 74, sy0 + 104), (sx0 + 112, sy0 + 104), (sx0 + 125, sy1 - 52), (sx0 + 63, sy1 - 52)], fill="#f36f42")
        draw.line((sx0 + 82, sy1 - 52, sx0 + 78, sy1 - 27), fill="#303039", width=8)
        draw.line((sx0 + 108, sy1 - 52, sx0 + 112, sy1 - 27), fill="#303039", width=8)
    draw.ellipse((x + width // 2 - 10, y + height - 18, x + width // 2 + 10, y + height - 7), fill="#ffffff")


def feature_graphic() -> None:
    image = Image.new("RGB", (1024, 500), "#fff5ec")
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, 1024, 14), fill="#ff5722")
    draw.rounded_rectangle((44, 72, 513, 428), radius=36, fill="#ffffff")
    draw.text((76, 121), "남친 카메라", font=font(67, bold=True), fill="#251b1a")
    draw.text((79, 232), "원하는 구도 그대로", font=font(29, bold=True), fill="#c84c24")
    draw.text((79, 283), "사진을 겹쳐 보고 맞춰 찍어요", font=font(22), fill="#5c514f")
    draw.rounded_rectangle((79, 352, 306, 390), radius=18, fill="#ffe4d1")
    draw.text((98, 356), "참고 사진 → 결과 사진", font=font(17, bold=True), fill="#a9401e")
    phone(draw, 594, 62, 180, 365, reference=True)
    phone(draw, 788, 62, 180, 365, reference=False)
    draw.line((748, 246, 789, 246), fill="#ff5722", width=7)
    draw.polygon([(787, 234), (805, 246), (787, 258)], fill="#ff5722")
    image.save(OUT / "feature_graphic_1024x500.png", optimize=True)


if __name__ == "__main__":
    icon()
    feature_graphic()
