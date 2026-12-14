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
      -- Wider and taller than the 80x40 default: mermaid flowcharts grow
      -- sideways and the stock width cuts them off.
      max_width = 100,
      max_height = 50,
    },
    convert = {
      -- Say so when mmdc fails. This defaults to false, which makes a broken
      -- diagram and a missing browser look the same as a terminal that cannot
      -- draw: no picture, no message, nothing to go on.
      notify = true,
    },
  },
}
