"""Makes fonts/kai.woff2, the brush-style Chinese font, with only the characters
the site uses. Run it after adding Chinese to a page (tests/site.test.ts fails
until then):

  npm pack lxgw-wenkai-screen-web, unpack it, pip install fonttools brotli
  python3 scripts/font.py UNPACKED/lxgwwenkaiscreen

The font is LXGW WenKai Screen, SIL Open Font License 1.1 (fonts/kai-OFL.txt).
"""
import glob
import sys
import tempfile
from pathlib import Path

from fontTools import merge, subset
from fontTools.ttLib import TTFont

site = Path(__file__).resolve().parent.parent
pages = [p for d in ("app", "lib") for p in (site / d).rglob("*.ts*")]
pages.append(site / "../../ios/AppStore/privacy-policy.md")
need = {ord(c) for p in pages for c in p.read_text("utf8") if 0x2E80 < ord(c) < 0xFB00 or 0xFF00 < ord(c) < 0xFF60}

parts, got = [], set()
with tempfile.TemporaryDirectory() as tmp:
    for f in sorted(glob.glob(sys.argv[1] + "/files/*.woff2") or glob.glob(sys.argv[1] + "/*.woff2")):
        font = TTFont(f)
        have = need & set(font.getBestCmap()) - got
        if not have:
            continue
        got |= have
        o = subset.Options()
        o.layout_features, o.hinting, o.notdef_outline = [], False, True
        o.drop_tables += ["GSUB", "GPOS", "GDEF", "vhea", "vmtx", "VORG", "BASE", "meta", "DSIG", "STAT"]
        s = subset.Subsetter(o)
        s.populate(unicodes=have)
        s.subset(font)
        font.flavor = None
        parts.append(f"{tmp}/{len(parts)}.ttf")
        font.save(parts[-1])
    out = merge.Merger().merge(parts)
    out.flavor = "woff2"
    out.save(site / "fonts/kai.woff2")
(site / "fonts/kai.txt").write_text("".join(map(chr, sorted(got))) + "\n", "utf8")
print(len(got), "characters; not in the font:", "".join(map(chr, sorted(need - got))) or "none")
