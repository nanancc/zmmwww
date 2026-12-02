# -*- coding: utf-8 -*-
import sys
from psd_tools import PSDImage

psd_path = r"c:\Users\user\.trae-cn\attachments\4f4ec01d-4258-48c0-aa2d-925b5754789c_66b2405c-d287-46b9-9641-2e848b3054c7_a1.psd"
psd = PSDImage.open(psd_path)

print("CANVAS: %dx%d" % (psd.width, psd.height))
print("color_mode=%s depth=%s" % (psd.color_mode, psd.depth))
print("=" * 80)

def walk(layers, depth=0):
    for layer in layers:
        indent = "  " * depth
        kind = layer.kind
        bbox = layer.bbox  # (x1, y1, x2, y2)
        w = bbox[2] - bbox[0]
        h = bbox[3] - bbox[1]
        info = "%s[%s] name=%r visible=%s bbox=(%d,%d,%d,%d) size=%dx%d" % (
            indent, kind, layer.name, layer.is_visible(),
            bbox[0], bbox[1], bbox[2], bbox[3], w, h
        )
        if psd.width and psd.height and w > 0 and h > 0:
            info += " ratio=(%.4f x %.4f of canvas)" % (w / psd.width, h / psd.height)
            info += " offset=(%.4f, %.4f)" % (bbox[0] / psd.width, bbox[1] / psd.height)
        print(info)
        if layer.is_group():
            walk(layer, depth + 1)

walk(psd)
