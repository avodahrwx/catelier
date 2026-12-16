A floating bar where each group of widgets sits on its own rounded pill. Its slots, from left to right, are `launcher`, `wm`, `window`, `time` (centered), `media`, `metrics`, `controls`, `status` and `power`. List widgets under these names in config.yaml.

A pill whose widgets all hide disappears, and so does its gap, so the bar never shows an empty pill.

A widget can ask for a hover highlight, a soft rounded box behind it while the pointer is over it, by declaring `readonly property bool hoverHighlight: true` on its root. It suits widgets that open a popup or menu when clicked.

With the Purrlescence theme, corners and spacing follow its radius and density settings. With any other theme, the pills use the theme's card color and Catelier's default sizes.

It's made for a bar at the top or bottom of the screen.
