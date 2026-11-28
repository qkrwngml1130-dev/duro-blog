---
name: blog-watermark
description: "Batch-stamps the user's #heebeom.log watermark onto blog photos — trigger is just sending a photo folder path"
metadata: 
  node_type: memory
  type: project
  originSessionId: 3efa1fa2-6444-4952-a445-35cc8166ba18
  modified: 2026-07-30T07:38:08.401Z
---

User stamps a `#heebeom.log` watermark onto their blog photos before uploading. **Trigger:** when they send a photo folder path (often with no other instruction), run the batch watermark script on it.

Script: `C:\Users\samsung\Documents\블로그_썸네일\add_watermark.ps1`

```
& add_watermark.ps1 -InDir "<photo folder>"
```

**Two approved presets — pick by post type:**
- **일상/육아 기록 (default):** centered, `-WidthRatio 0.35 -Opacity 30` — just run with no options.
- **협찬·체험단 리뷰:** `-Position bottomright -WidthRatio 0.50 -Opacity 40`. Reason: brands may reuse the photos and some prohibit watermarks, and a centered mark covers the product. The user asked about this explicitly and agreed. If a folder name looks like a product review (brand name, 리뷰, 체험단), use this preset or ask which one.

Defaults baked into the script are the 일상 preset: watermark **centered**, width = **35% of photo width**, **30% opacity**, JPEG quality 92. Output goes to a **`워터마크완료` subfolder inside the source folder** — the user explicitly asked for this; originals are never modified. Options if they want changes: `-WidthRatio`, `-Opacity`, `-Position` (center|bottomright|bottomleft), `-WatermarkPath`, `-InFile` (single file), `-OutDir`.

Approved watermark file: `C:\Users\samsung\Desktop\워터마크_한줄_최종.png` (single-line "#heebeom.log", Georgia serif, 400x200 transparent PNG). A two-line variant exists at `워터마크_두줄_최종.png` — user compared both and chose the single line. Other rejected size experiments sit in `C:\Users\samsung\Desktop\워터마크_크게\`.

The script auto-trims the watermark PNG's transparent padding before scaling, so the visible glyphs are what get sized to WidthRatio.

**Masking personal info (often requested alongside watermarking):** script `C:\Users\samsung\Documents\블로그_썸네일\blur_regions.ps1`

```
& blur_regions.ps1 -InFile <img> -OutFile <img> -Rects "x,y,w,h; x,y,w,h" [-BlockSize 12] [-Solid]
```

Run the masking FIRST, then watermark the masked file. The user **prefers blur over solid boxes** — blur looks cleaner on the blog. Only fall back to `-Solid` if blur genuinely can't be made unreadable, and say so.

Two hard-won gotchas:
1. GDI+ skips rendering when the downscaled thumbnail is ≤1px in a dimension, so the "blur" silently does nothing and the text stays readable. Fixed by clamping sw/sh to min 2 and using the dest-rect-only `DrawImage` overload (the srcRect overload also drops small sources). Don't reintroduce either pattern.
2. **Always verify the blur numerically before reporting done** — sample pixel R values across the masked rect and check min/max spread. Readable text shows a spread of ~70+; properly blurred is under ~35; solid fill is ~2. Visual inspection alone missed this twice and the user had to point it out.

To find the rects, crop-and-zoom the candidate regions with NearestNeighbor scaling and read coordinates off the zoom, then map back (actual = cropOrigin + displayed/scale). Naver screenshots are ~1:1 so the Read tool's displayed size usually equals actual pixels, but confirm with Bitmap.Width/Height.

**Why the batch approach:** Naver's built-in 서명 feature caps the signature image at 400x200px and places it at native pixel size, so the watermark looked tiny on high-res photos and large on small ones. Stamping it ourselves at a % of photo width makes it consistent. Don't suggest going back to Naver's 서명 for sizing complaints. See [[blog-thumbnail-toolkit]] and [[user-blog-duduvermi]].
