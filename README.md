HoverBorder 0.9

HoverBorder is an experimental macOS utility that attempts to make it easier to identify and interact with windows by highlighting the window currently beneath the hovering mouse cursor. 

HoverBorder attempts to mimic the behavior of certain window managers on Linux, including Hyprland on Omarchy, that show a border on windows on mouse over.

The goal is to provide a visible, customizable border around the window under the pointer, helping users quickly identify individual windows in a busy desktop environment, and aid in window management.

Features

* Detects the window beneath the mouse cursor.
* Attempts to highlight both foreground and background windows.
* Draws a customizable border around the target window.
* Adjustable border color, opacity, thickness, and glow (but glow effect is currently not great).
* Rounded and square border styles.
* Lightweight window detection using on-screen window information.
* Designed to work without requiring Accessibility permissions.

Known Issues

HoverBorder 0.9 is an early experimental release. Window detection and overlay positioning are still being refined, and several visual and behavioral issues remain.

- Border positioning near the top of the screen

The border can unexpectedly separate from the window when the target window is positioned close to the top edge of the display. The border may appear offset or displaced, as though an invisible buffer is pushing it away from the window.

- Glow rendering

The border glow does not yet blend naturally with the surrounding desktop or window contents. The glow effect is weak, and can appear too sharp, overly prominent, or visually disconnected from the border.

- Border tracking during window movement

The border does not consistently remain attached to the target window as the window moves. During dragging or repositioning, the border may lag behind, shift, or temporarily become misaligned.

- General overlay behavior

Because HoverBorder uses a separate transparent overlay window, maintaining precise alignment and correct window ordering across different macOS window configurations remains a work in progress.

Development Status

HoverBorder 0.9 is a proof of concept and is not yet considered a stable release.

The primary objective is to establish reliable window detection and overlay placement for both foreground and background windows. Further work will focus on improving border tracking, correcting edge-positioning issues, and refining the glow rendering.

Feedback, bug reports, suggestions, total rewrites, general improvements, etc are welcome.
