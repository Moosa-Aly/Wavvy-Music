"""
Convert the Wavvy SVG logo to a transparent PNG using Pillow.
Draws the same wave curves from the SVG manually.
"""
from PIL import Image, ImageDraw

def bezier_quadratic(p0, p1, p2, steps=100):
    """Generate points along a quadratic bezier curve."""
    points = []
    for i in range(steps + 1):
        t = i / steps
        x = (1-t)**2 * p0[0] + 2*(1-t)*t * p1[0] + t**2 * p2[0]
        y = (1-t)**2 * p0[1] + 2*(1-t)*t * p1[1] + t**2 * p2[1]
        points.append((x, y))
    return points

def draw_thick_curve(draw, points, color, width):
    """Draw a thick curve by drawing multiple offset lines."""
    for i in range(len(points) - 1):
        draw.line([points[i], points[i+1]], fill=color, width=width)
    # Round caps at start and end
    r = width // 2
    draw.ellipse([points[0][0]-r, points[0][1]-r, points[0][0]+r, points[0][1]+r], fill=color)
    draw.ellipse([points[-1][0]-r, points[-1][1]-r, points[-1][0]+r, points[-1][1]+r], fill=color)

def main():
    size = 512
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))  # Transparent
    draw = ImageDraw.Draw(img)

    orange = (255, 95, 31, 255)
    orange_dim = (255, 95, 31, 102)  # 0.4 opacity

    # First wave (main, thick) - from SVG path
    # M140 320 C... 165,240 200,240 ... C... 285,192 320,192
    wave1_seg1 = bezier_quadratic((140, 320), (165, 240), (200, 240), 80)
    wave1_seg2 = bezier_quadratic((200, 240), (235, 240), (260, 320), 80)
    wave1_seg3 = bezier_quadratic((260, 320), (285, 192), (320, 192), 80)
    wave1_seg4 = bezier_quadratic((320, 192), (355, 192), (380, 320), 80)
    wave1 = wave1_seg1 + wave1_seg2 + wave1_seg3 + wave1_seg4

    # Second wave (dimmer, thinner)
    wave2_seg1 = bezier_quadratic((140, 360), (165, 280), (200, 280), 80)
    wave2_seg2 = bezier_quadratic((200, 280), (235, 280), (260, 360), 80)
    wave2_seg3 = bezier_quadratic((260, 360), (285, 232), (320, 232), 80)
    wave2_seg4 = bezier_quadratic((320, 232), (355, 232), (380, 360), 80)
    wave2 = wave2_seg1 + wave2_seg2 + wave2_seg3 + wave2_seg4

    # Draw waves
    draw_thick_curve(draw, wave1, orange, 40)
    draw_thick_curve(draw, wave2, orange_dim, 24)

    # Crop to just the wave area with some padding
    padding = 30
    left = 140 - padding
    top = 192 - padding - 20
    right = 380 + padding
    bottom = 380 + padding
    img_cropped = img.crop((left, top, right, bottom))

    # Save full and cropped versions
    img.save('public/wavvy_logo_full.png', 'PNG')
    img_cropped.save('public/wavvy_logo.png', 'PNG')
    print(f"Saved wavvy_logo.png ({img_cropped.size[0]}x{img_cropped.size[1]})")
    print(f"Saved wavvy_logo_full.png ({size}x{size})")

if __name__ == '__main__':
    main()
