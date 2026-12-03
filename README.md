## HoverBorder 0.96

HoverBorder is an experimental macOS utility designed to make it easier to identify individual windows on a crowded desktop.

It highlights the window directly beneath the mouse cursor with a customizable visual effect, without bringing that window to the foreground or changing the current application focus. This also allows HoverBorder to identify and highlight background windows, even when they are partially covered by other windows.

Version 0.96 introduces multiple improvements, bug fixes, improved handling of overlapping windows and border rendering, redesigned preference interface with three customizable highlighting styles; Border, Glow, and Shadow.

## Features

Three Highlighting Styles

Choose how HoverBorder identifies the window beneath the pointer:

* Border: Draws a clean, customizable outline around the target window.
* Glow: Creates an exterior glow around the window to make it stand out against the desktop.
* Shadow: Adds a soft drop-shadow effect to visually distinguish the target window from surrounding windows.

Background Window Detection

HoverBorder can identify windows beneath the mouse cursor without activating them. This includes background windows that are partially obscured by other applications.

The goal is to make it possible to visually identify windows without changing the active application or disturbing the current workflow.

Foreground-Window Occlusion Clipping

When highlighting a background window, HoverBorder attempts to restrict the effect to the portions of that window that are actually visible.

Foreground windows are treated as occluders, preventing the highlight from unnecessarily drawing over windows positioned in front of the target.

Customizable Appearance

Adjust the visual properties of each highlighting style:

* Border color, including preset colors and native macOS color selection.
* Border thickness.
* Corner radius.
* Overall opacity.
* Glow size.
* Shadow size.
* Shadow intensity.

The default corner radius is 14 pt.

Context-Sensitive Preferences

The preferences interface displays settings relevant to the selected highlighting style, keeping the controls focused and reducing unnecessary clutter.

Menu Bar Interface

HoverBorder runs as a menu bar utility, providing convenient access to its preferences without requiring a permanent Dock icon or main application window.

Known Issues and Limitations

HoverBorder 0.96 remains experimental. Some functionality is incomplete, and behavior can vary depending on the macOS window manager and other applications running concurrently.

* Custom color selection: The native macOS color picker is not yet working reliably. Preset colors are available, but custom color selection remains a known issue.
* Compatibility with focus and window-effect utilities: HoverBorder currently conflicts with certain applications that modify or overlay macOS windows, including FocusBlur. When these applications are running concurrently, HoverBorder’s highlighting effect may fail to render entirely.
* Window tracking: Highlight positioning and tracking are still being refined. The border or effect may not remain perfectly aligned with windows as they move or resize.
* Occlusion handling: Foreground-window clipping is experimental. Some overlapping window configurations may produce imperfect clipping or unexpected visual artifacts.
* Visual rendering: Glow and shadow effects may not blend or render exactly as intended in every situation.

Development Status

HoverBorder 0.96 is a work in progress and should be considered an experimental release rather than a finished utility.

The central objective is to provide a reliable way to identify any window beneath the mouse cursor, including background windows, without activating it or changing application focus.

Future development will focus on improving window tracking, refining occlusion handling, resolving compatibility issues with other window-management and visual-effect applications, and completing custom color selection.

Feedback, bug reports, and suggestions are welcome.
