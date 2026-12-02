## Release Notes

**HoverBorder 0.95**

Complete rewrite. HoverBorder Redux, versioned as 0.95. 

HoverBorder is a macOS utility that highlights the window beneath your hovered mouse cursor with a customizable border or glow, including windows in the background. HoverBorder is an experimental approach to improving window visibility and navigation on the Mac.

HoverBorder attempts to mimic the mouse-hover border effect on windows found in some Linux window managers, like Omarchy. 

### What's New

- Fully rewritten from the ground up
- Glow / drop-shadow mode: attempting to render a soft glow outside the window edges, but right now it's just basically an exterior border
- Occlusion-aware rendering: border/glow is clipped where foreground windows overlap the hovered window
- Menu drop-down preferences include border color, width, corner radius, opacity, style, glow size
- Menu bar–only app, no Dock icon

### Known Bugs

- **Custom color picker does not work** — selecting a color via "Custom" has no effect
- **Glow renders incorrectly** — should behave as an adjustable drop-shadow on the *outside* of the window; currently the falloff/clip is not quite right
- **Border draws over the Dock** — the overlay panel is not clipped to the Dock region
- **Border appears around Stage Manager previews** — the window list filter does not exclude Stage Manager's preview thumbnails
- **Border drifts during fast window movement** — the 50 ms poll interval is not responsive enough; the border lags or detaches when a window is dragged quickly

