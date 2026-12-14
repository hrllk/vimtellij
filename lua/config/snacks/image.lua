------------------------------
-- image options
-- Opening an image file still shows it in the buffer. Drawing images and
-- ```mermaid blocks inside markdown is off: without the unicode placeholders
-- of the kitty graphics protocol, which wezterm lacks, Snacks falls back to a
-- float placed by cursor position, and under tmux that float rescales and
-- drifts as the cursor moves. Mermaid blocks are drawn as text on request
-- instead; see config.markdown_mermaid.
------------------------------
return {
  image = {
    doc = {
      enabled = false,
    },
  },
}
