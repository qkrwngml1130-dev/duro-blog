---
name: blog-thumbnail-toolkit
description: Reusable PowerShell tool that makes Naver blog cover thumbnails from a photo + text — trigger phrase "썸네일 제작해줘"
metadata: 
  node_type: memory
  type: project
  originSessionId: 3efa1fa2-6444-4952-a445-35cc8166ba18
  modified: 2026-08-10T12:37:39.206Z
---

**FULLY FINALIZED design (confirmed 2026-07-20).** Naver blog cover image (대표사진): square, translucent white **arch-shaped** card over the photo, a small **beige/pastel flower icon** at top, brand line `#오늘의 기록` (NanumGothic), big multi-line **title in Nanum Pen Script handwriting font**, bottom hashtags (NanumGothic). User explicitly said "이걸로 최종확정할게" — do not redesign further unless explicitly asked. It went through many rejected iterations (see history below) before landing here.

**Trigger phrase:** when the user says **"썸네일 제작해줘"**, they mean: run this toolkit with a photo (if they attach/reference one) + 내용 (title) + 태그 (tags). Request format:
> 썸네일 제작해줘
> 내용: 우리 아기 \ 귀여워   (or a single line, e.g. "제품리뷰")
> 태그: #아기 #신생아 #쵸기여워

`내용` maps to `-Title` (split multi-line parts on `|` **or** `\` — user's keyboard has no `|` key so they use `\`; script's split regex is `[|\\]`, else pass as single line). `태그` maps to `-Tags` verbatim. If they mention/attach a photo, pass it as `-InPath`; otherwise the script falls back to a soft beige gradient background.

Toolkit lives in `C:\Users\samsung\Documents\블로그_썸네일\`:
- `make_thumb.ps1` — generator (System.Drawing, no Python needed). Defaults baked in: `-Brand "#오늘의 기록"`, `-CardShape "arch"`, `-CardAlpha 170`, `-LogoPath` → `flower_icon.png`, `-BrandFont "NanumGothic"` (used for brand line + tags, kept as a clean gothic for legibility at small size), `-TitleFontFile` → `NanumPenScript-Regular.ttf` in the same folder (loaded via PrivateFontCollection so it always works regardless of OS-level font install state — system-wide install via registry didn't take effect in a fresh process, so the script loads the ttf directly instead).
- `flower_icon.png` — beige/pastel 6-petal flower blob icon with a cream oval "hole" center, redrawn from a user-supplied reference photo. FINAL approved mascot graphic — do not swap back to a cat icon or mini-arch decoration.
- `NanumPenScript-Regular.ttf` — 나눔손글씨 펜 (Naver/NHN Corporation), SIL Open Font License 1.1, sourced from Google Fonts' official repo (github.com/google/fonts). Fully free for commercial use including in generated images; the only OFL restriction is against reselling/redistributing the font FILE itself without the license — irrelevant here since only rendered thumbnail images are published. User asked about copyright and this was confirmed by fetching the actual OFL.txt from the source repo.

Usage: `& make_thumb.ps1 -InPath <photo|omit> -Title "줄1\줄2" -Tags "#태그 #태그" -OutPath <out.png>`. Output 1080x1080 PNG. Title auto-shrinks to fit the arch width (measured by glyph-outline bounds, not MeasureString, so the Pen font's tails count), and the title StringFormat uses `NoClip` so tall handwriting strokes aren't clipped at the top.

**2026-07-26 detour + revert:** the user briefly asked to scrap the arch design and try new styles (a bold-title white card with a number badge, then a "warm trust" beige rounded card centered on the photo). They rejected both and said **"앞으로 썸네일 제작은 예전 썸네일 양식으로 할게"** — the arch design was restored as `make_thumb.ps1`, and the rejected rounded-card version is parked as `make_thumb_card_보관.ps1` in the same folder. Treat the arch style as the standing default; don't propose redesigns.

If the user gives a transparent-background PNG (e.g. an extracted illustration) as the photo, composite it onto a beige gradient square first, then pass that as `-InPath` — feeding the transparent PNG directly leaves the background black. `make_bg.ps1` in the same folder does this: `& make_bg.ps1 -InPath <투명png> -OutPath <배경\x_bg.png>`.

**Default photo when none is given:** the user usually omits the photo and expects the same illustration as last time. Ready-made composites live in `C:\Users\samsung\Documents\블로그_썸네일\배경\` (`baby2_bg.png`, `baby3_bg.png`) — baby_2 has been the running default. Keep these in that folder, never in the session scratchpad: composites parked in scratchpad got wiped mid-session and a thumbnail silently rendered with a blank beige background. Source illustrations are in `C:\Users\samsung\Desktop\아기얼굴_분리\` (baby_1..baby_6).

**History of rejected directions** (context only, don't repeat): originally tried a cat mascot (다롱이) — kawaii big-eyes+blush (too childish/유치), thin line-art, plain silhouette, chunky sticker-style tabby cat (briefly approved, then dropped) — ended up with no cat icon at all. Also tried a "mini arch inside the big arch" line decoration — replaced by the flower icon. For font, compared Malgun Gothic vs NanumGothic vs Han Santteut Dotum vs Hancom Gothic (picked NanumGothic as the base/brand font), then further compared Hancom MalangMalang and Hancom Hoonminjeongeum_V as "handwriting-ish" options (too similar to Nanum / too heavy brush-style respectively) before installing the real Nanum Pen Script font specifically for the title.

Gotcha: PowerShell 5.1 reads .ps1 as ANSI — Korean in the script must be saved UTF-8 **with BOM** (`Set-Content -Encoding UTF8`), or it corrupts. Pass Korean paths/args from the native PowerShell tool (fine there). Also `python` on this PC is only a Microsoft Store stub — use .NET System.Drawing via PowerShell for image work. See [[user-blog-duduvermi]].
