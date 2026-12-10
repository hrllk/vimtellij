------------------------------
-- markdown rendering
-- render Markdown syntax and code blocks in the editor
------------------------------
return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-mini/mini.nvim" },
    ---@module "render-markdown"
    ---@type render.md.UserConfig
    opts = {
      -- Extend the '[~]' highlight, icons included, over the item's sub-items.
      custom_handlers = require("config.markdown_task_scope").handlers(),
      html = {
        comment = {
          conceal = false,
        },
      },
      checkbox = {
        -- task 상태 표기. '[ ]'와 '[x]'는 markdown 문법이라 여기 없어도 동작한다.
        -- raw 는 소문자로 비교되며, 대괄호 뒤에 공백이 있어야 치환된다.
        --
        -- 색 기준 (sonokai 6색 + 회색 안에서 고른다. 상태가 더 많아 색은 겹친다)
        --   관례를 따르는 색: 빨강(Error)=막힘, 노랑(Warn)=대기, 초록(Ok)=검증, 회색(Comment)=취소
        --   하는 일의 종류로 묶는 색: 보라(Hint)=생각, 파랑(Info)=조사·정의, 주황(Constant)=실행
        --   그래서 진행 단계는 보라 -> 파랑 -> 주황 -> 초록 순으로 바뀐다.
        --   같은 색끼리는 아이콘 모양으로 구분한다 (예: progress ▶ / waiting ⏸).
        custom = {
          todo = { raw = "[-]", rendered = "󰥔 ", highlight = "RenderMarkdownTodo" },
          waiting = { raw = "[>]", rendered = "󰏥 ", highlight = "DiagnosticWarn" },
          -- 진행 단계: PLANNING -> SPECIFYING -> IMPLEMENTING -> REVIEWING(TESTING)
          planning = { raw = "[p]", rendered = "󱃔 ", highlight = "DiagnosticHint" },
          specifying = { raw = "[s]", rendered = "󰈮 ", highlight = "DiagnosticInfo" },
          implementing = { raw = "[i]", rendered = "󰖷 ", highlight = "Constant" },
          reviewing = { raw = "[r]", rendered = "󰨮 ", highlight = "DiagnosticOk" },
          -- 조사 상태: 분석 / 확인
          analyzing = { raw = "[a]", rendered = "󰍉 ", highlight = "DiagnosticInfo" }, -- md-magnify
          checking = { raw = "[c]", rendered = "󰏒 ", highlight = "DiagnosticOk" }, -- md-owl
          progress = { raw = "[/]", rendered = "󰐌 ", highlight = "Constant" },
          blocked = { raw = "[!]", rendered = "󰗖 ", highlight = "DiagnosticError" },
          question = { raw = "[?]", rendered = "󰘥 ", highlight = "DiagnosticHint" },
          cancelled = { raw = "[~]", rendered = "󰅘 ", highlight = "Comment" },
        },
      },
    },
  },
}
