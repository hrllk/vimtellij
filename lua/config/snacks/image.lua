------------------------------
-- image options
-- Render the ```mermaid blocks of a markdown file as a picture. Snacks shells
-- out to mmdc for the conversion, so `npm i -g @mermaid-js/mermaid-cli` is a
-- prerequisite; ImageMagick is not, since mmdc already emits PNG. npm blocks
-- the postinstall script of puppeteer, which mmdc drives, so the browser it
-- needs has to be fetched on its own:
--   npm i -g --allow-scripts=puppeteer @mermaid-js/mermaid-cli
--
-- Rendering the picture inline, inside the buffer, needs the terminal to
-- support the unicode placeholders of the kitty graphics protocol. wezterm
-- does not, so Snacks turns inline off on its own and falls back to a floating
-- window that follows the cursor. Keeping inline enabled here means moving to
-- ghostty or kitty needs no change to this file.
------------------------------
return {
  image = {
    doc = {
      inline = true,
      float = true,
      -- Below the 80x40 default. wezterm draws the picture over the cells
      -- rather than into a region it clips, so a float taller than the window
      -- spills past the tabline and over the buffer instead of being cut off.
      max_width = 80,
      max_height = 30,
    },
    convert = {
      -- Say so when mmdc fails. This defaults to false, which makes a broken
      -- diagram and a missing browser look the same as a terminal that cannot
      -- draw: no picture, no message, nothing to go on.
      notify = true,
      -- Draw on a solid white sheet with mermaid's light theme, instead of the
      -- stock `-b transparent -t dark`.
      --
      -- Transparent is what makes the buffer text show through the diagram:
      -- without unicode placeholders there is no concealed region behind the
      -- picture, so whatever the cells already held stays visible. And the
      -- notes here paint their own panels with light fills, `rect rgb(235,
      -- 245, 255)` and the like, which the dark theme then writes light text
      -- onto. Light theme on white reads both correctly.
      mermaid = { "-i", "{src}", "-o", "{file}", "-b", "white", "-t", "neutral", "-s", "{scale}" },
    },
  },
}
