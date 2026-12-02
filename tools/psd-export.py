# -*- coding: utf-8 -*-
import os
from psd_tools import PSDImage

psd_path = r"c:\Users\user\.trae-cn\attachments\4f4ec01d-4258-48c0-aa2d-925b5754789c_66b2405c-d287-46b9-9641-2e848b3054c7_a1.psd"
out_dir = r"C:\Users\user\Documents\Trae-CN\temp_20261202_02\tools"
psd = PSDImage.open(psd_path)

# 1) full composite
comp = psd.composite()
comp.save(os.path.join(out_dir, "psd-composite.png"))
print("composite:", comp.size)

for layer in psd:
    safe = layer.name.replace("/", "_")
    img = layer.topil()
    if img is None:
        print(layer.name, "-> no pixels")
        continue
    p = os.path.join(out_dir, "psd-layer-%s.png" % safe)
    img.save(p)
    print(layer.name, "render:", img.size, "bbox:", layer.bbox)

# 2) smart object embedded original if accessible
yj = [l for l in psd if l.name == "yj"][0]
print("yj kind:", yj.kind)
for attr in ("smart_image", "embedded_image", "smart_object"):
    print("has %s: %s" % (attr, hasattr(yj, attr)))
try:
    si = yj.smart_image()
    sp = os.path.join(out_dir, "psd-smartobject-original.png")
    si.save(sp)
    print("smart object original:", si.size, "->", sp)
except Exception as e:
    print("smart_image() failed:", repr(e))
