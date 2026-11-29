#!/usr/bin/env python3
"""Renders the fork's cat logo (branding/fork/cat.svg) into every committed
icon of the app, at the size and PNG colour type each file already has.
Needs rsvg-convert (librsvg2-bin) and ImageMagick 7 (magick).

Usage: python3 -I branding/fork/build-fork-icons.py
Upstream's branding/source/logo.svg stays untouched; the background stays
Vikunja blue so that app/test/app/app_icons_test.dart holds."""
import glob
import os
import re
import struct
import subprocess
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
APP = os.path.join(ROOT, 'app')
RES = os.path.join(APP, 'android/app/src/main/res')
ICONSET = os.path.join(APP, 'ios/Runner/Assets.xcassets/AppIcon.appiconset')
BLUE = '#196AFF'

with open(os.path.join(ROOT, 'branding/fork/cat.svg'), encoding='utf-8') as f:
    DEFS = re.search(r'<defs>.*</defs>', f.read(), re.S).group(0)

# The cat's drawing spans about x 150..874, y 120..851; (512, 490) is its
# middle. place() centres it at (cx, cy) with the given scale.
def place(scale, cx=512, cy=512):
    return f'translate({cx} {cy}) scale({scale}) translate(-512 -490)'

CAT = '<use href="#cat"/>'


def glyph(transform, mask_id):
    """White glyph: the silhouette with the eyes, nose and mouth cut out."""
    return (f'<g transform="{transform}"><mask id="{mask_id}">'
            '<g fill="#fff"><use href="#silhouette"/></g><g fill="#000"><use href="#cutouts"/></g></mask>'
            f'<rect x="-1024" y="-1024" width="3072" height="3072" fill="#fff" mask="url(#{mask_id})"/></g>')


# Adaptive layers: everything inside the 66 dp safe zone (radius 313 px of
# 1024 around the centre); the ear tips are the farthest point (~446 px).
ADAPTIVE = 0.67

VARIANTS = {
    'background': f'<rect width="1024" height="1024" fill="{BLUE}"/>',
    'foreground': f'<g transform="{place(ADAPTIVE)}">{CAT}</g>',
    # Without whiskers the glyph is smaller, so it can be a little larger.
    'monochrome': glyph(place(0.72), 'mono'),
    'legacy': f'<rect x="40" y="40" width="944" height="944" rx="190" fill="{BLUE}"/>'
              f'<g transform="{place(0.86)}">{CAT}</g>',
    'ios': f'<rect width="1024" height="1024" fill="{BLUE}"/><g transform="{place(0.86, cy=530)}">{CAT}</g>',
    'ios-dark': f'<g transform="{place(0.86, cy=530)}">{CAT}</g>',
    'logo': f'<circle cx="512" cy="512" r="512" fill="{BLUE}"/><g transform="{place(0.80, cy=530)}">{CAT}</g>',
    # Status bar: inside the 22 dp live area of 24 dp.
    'notification': glyph(place(1.18), 'note'),
}

COLOR_TYPES = {2: 'TrueColor', 4: 'GrayscaleAlpha', 6: 'TrueColorAlpha'}


def png_header(path):
    with open(path, 'rb') as f:
        data = f.read(26)
    width, height = struct.unpack('>II', data[16:24])
    return width, height, data[25]


def targets():
    for path in glob.glob(f'{RES}/mipmap-*dpi/ic_launcher.png'):
        yield path, 'legacy'
    for layer in ('background', 'foreground', 'monochrome'):
        for path in glob.glob(f'{RES}/drawable-*dpi/ic_launcher_{layer}.png'):
            yield path, layer
    for path in glob.glob(f'{RES}/drawable-*dpi/ic_notification.png'):
        yield path, 'notification'
    for path in glob.glob(f'{ICONSET}/Icon-App-*.png'):
        name = os.path.basename(path)
        if name.startswith('Icon-App-Dark-'):
            yield path, 'ios-dark'
        elif name.startswith('Icon-App-Tinted-'):
            yield path, 'ios-tinted'
        else:
            yield path, 'ios'
    for path in glob.glob(f'{APP}/assets/branding/**/logo.png', recursive=True):
        yield path, 'logo'


def main():
    with tempfile.TemporaryDirectory() as tmp:
        masters = {}
        for name, body in VARIANTS.items():
            svg = os.path.join(tmp, f'{name}.svg')
            with open(svg, 'w', encoding='utf-8') as f:
                f.write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" '
                        f'width="1024" height="1024">{DEFS}{body}</svg>')
            png = os.path.join(tmp, f'{name}.png')
            subprocess.run(['rsvg-convert', '-w', '4096', '-h', '4096', '-o', png, svg], check=True)
            masters[name] = png
        # The tinted icon: the dark icon in grey, as flutter_launcher_icons does.
        tinted = os.path.join(tmp, 'ios-tinted.png')
        subprocess.run(['magick', masters['ios-dark'], '-colorspace', 'Gray', '-colorspace', 'sRGB', tinted],
                       check=True)
        masters['ios-tinted'] = tinted
        count = 0
        for path, variant in sorted(targets()):
            width, height, colour_type = png_header(path)
            command = ['magick', masters[variant], '-filter', 'Lanczos', '-resize', f'{width}x{height}']
            if variant in ('notification', 'monochrome'):
                # Lanczos rings: only the alpha may vary, the colour stays white.
                command += ['-fill', 'white', '-colorize', '100%']
            if colour_type == 2:
                command += ['-background', BLUE, '-alpha', 'remove', '-alpha', 'off']
            elif colour_type == 4:
                command += ['-alpha', 'extract', '-background', 'white', '-alpha', 'shape']
            command += ['-strip', '-define', f'png:color-type={colour_type}', f'PNG:{path}']
            subprocess.run(command, check=True)
            after = png_header(path)
            if after != (width, height, colour_type):
                raise SystemExit(f'{path}: {after} instead of {(width, height, colour_type)}')
            count += 1
        print(f'{count} icons written')
        preview = os.path.join(ROOT, 'branding/fork/preview.png')
        subprocess.run(['magick', masters['ios'], masters['logo'], masters['foreground'],
                        masters['notification'], '-resize', '256x256', '-background', '#808080',
                        '+append', '-strip', preview], check=True)
        print(f'preview: {preview}')


if __name__ == '__main__':
    main()
