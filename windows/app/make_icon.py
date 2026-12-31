"""由 assets/icon.png 生成 app.ico 和嵌进 exe 的图标资源 rsrc_windows_amd64.syso。换图标时才需要运行，要装 Pillow。"""
import io, struct, pathlib
from PIL import Image, ImageDraw

here = pathlib.Path(__file__).resolve().parent
src = Image.open(here.parents[1] / "assets/icon.png").convert("RGB")
images = []
for n in (16, 20, 24, 32, 40, 48, 64, 128, 256):
    mask = Image.new("L", (n * 8, n * 8), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, n * 8 - 1, n * 8 - 1), n * 8 * 0.2, 255)
    im = src.resize((n, n), Image.LANCZOS)
    im.putalpha(mask.resize((n, n), Image.LANCZOS))
    if n == 256:
        b = io.BytesIO(); im.save(b, "PNG"); d = b.getvalue()
    else:
        r, g, bl, a = im.transpose(Image.FLIP_TOP_BOTTOM).split()
        d = struct.pack("<IiiHHIIiiII", 40, n, n * 2, 1, 32, 0, 0, 0, 0, 0, 0) + Image.merge("RGBA", (bl, g, r, a)).tobytes() + bytes((n + 31) // 32 * 4 * n)
    images.append((n, d))

head, off = struct.pack("<HHH", 0, 1, len(images)), 6 + 16 * len(images)
group = head
for i, (n, d) in enumerate(images, 1):
    e = struct.pack("<BBBBHHI", n % 256, n % 256, 0, 0, 1, 32, len(d))
    head += e + struct.pack("<I", off); group += e + struct.pack("<H", i); off += len(d)
(here / "app.ico").write_bytes(head + b"".join(d for _, d in images))

# 资源目录：类型 -> 编号 -> 语言 -> 数据，按 COFF 目标文件写出，go build 会自动链接
tree = [(3, [(i, d) for i, (_, d) in enumerate(images, 1)]), (14, [(1, group)])]
leaves = [d for _, items in tree for _, d in items]
dirsz = lambda k: 16 + 8 * k
p2 = dirsz(len(tree)); p3 = p2 + sum(dirsz(len(it)) for _, it in tree); pe = p3 + len(leaves) * dirsz(1); pd = pe + 16 * len(leaves)
table = lambda k: struct.pack("<IIHHHH", 0, 0, 0, 0, 0, k)
l1, l2, l3, ents, data, relocs = table(len(tree)), b"", b"", b"", b"", b""
k = 0
for t, items in tree:
    l1 += struct.pack("<II", t, 0x80000000 | p2 + len(l2)); l2 += table(len(items))
    for i, d in items:
        l2 += struct.pack("<II", i, 0x80000000 | p3 + len(l3)); l3 += table(1) + struct.pack("<II", 1033, pe + 16 * k)
        relocs += struct.pack("<IIH", pe + 16 * k, 0, 3)
        ents += struct.pack("<IIII", pd + len(data), len(d), 0, 0); data += d + bytes(-len(d) % 8); k += 1
raw = l1 + l2 + l3 + ents + data
sec = struct.pack("<8sIIIIIIHHI", b".rsrc", 0, 0, len(raw), 60, 60 + len(raw), 0, k, 0, 0x40000040)
sym = struct.pack("<8sIhHBB", b".rsrc", 0, 1, 0, 3, 0)
obj = struct.pack("<HHIIIHH", 0x8664, 1, 0, 60 + len(raw) + len(relocs), 1, 0, 0) + sec + raw + relocs + sym + struct.pack("<I", 4)
(here / "rsrc_windows_amd64.syso").write_bytes(obj)
