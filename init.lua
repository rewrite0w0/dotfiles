-- ============================================================================
-- Neovim 설정 (init.lua) — Vim-only 워크플로 (macOS / Debian, Go + Rust + TS/JS)
-- ============================================================================
--
-- 📂 저장 위치
--   macOS / Linux(Debian) : ~/.config/nvim/init.lua
--
-- ============================================================================
-- 🧹 처음부터 새로 설치하는 순서 (기존 설정/플러그인/Mason 도구 전부 삭제)
-- ============================================================================
-- 0) Neovim 버전 확인 (0.11 이상 필요: vim.lsp.config, vim.diagnostic.jump,
--    nvim-treesitter main 브랜치 사용)
--      nvim --version | head -1
--      macOS : brew install neovim   (또는 brew upgrade neovim)
--      Debian: apt 버전이 낮으면 GitHub releases(neovim/neovim)의
--              최신 tarball / AppImage 를 설치
--
-- 1) 기존 설정 백업 + 삭제
--      mv ~/.config/nvim ~/.config/nvim.bak
--      rm -rf ~/.local/share/nvim ~/.local/state/nvim ~/.cache/nvim
--    - lazy-lock.json 은 ~/.config/nvim 안에 있어서 위 mv 로 같이 치워집니다.
--      lock 파일에는 예전 플러그인 버전이 고정돼 있어, 남아 있으면 새로 설치해도
--      옛 버전으로 복원되므로 새 설치 때는 반드시 없어야 합니다.
--    - 폴더는 그대로 두고 init.lua 만 교체하는 경우에는 lock 파일만 따로 지우세요:
--      rm -f ~/.config/nvim/lazy-lock.json
--    (롤백: mv ~/.config/nvim.bak ~/.config/nvim)
--
-- 2) 사전 도구 설치 → 파일 맨 아래 "📦 사전 설치" 참고 (설치 후 새 터미널 열기)
--      확인: git --version && node -v && go version && cargo --version
--
-- 3) 이 파일을 ~/.config/nvim/init.lua 로 저장
--      mkdir -p ~/.config/nvim
--
-- 4) nvim 실행 → 아래가 자동으로 순서대로 진행됩니다 (몇 분 소요, 중간 경고는 정상)
--      lazy.nvim clone → 플러그인 설치 → blink.cmp 빌드 → treesitter 파서 설치
--      → Mason 이 LSP 서버 / goimports 설치
--    끝날 때까지 기다린 뒤 nvim 을 한 번 종료하고 다시 켜세요.
--
-- 5) 설치 확인
--      :Lazy                   플러그인 전부 설치됐는지 (에러 표시 없는지)
--      :Mason                  ts_ls html cssls jsonls rust_analyzer biome gopls goimports
--      :checkhealth vim.lsp    LSP 상태
--    Go/Rust 파일을 열어 K(호버), gd(정의 이동), 저장 시 포맷이 되는지 확인
--
-- ⚠️ 문제 해결
--   blink.cmp 빌드 실패 : :Lazy 에서 blink.cmp 에 커서를 두고 gb 로 재빌드.
--                         (cargo 가 PATH 에 있어야 함. 실패해도 fuzzy.implementation 이
--                          "prefer_rust" 라 Lua 구현으로 자동 대체되어 동작은 함)
--   No parser for language "vimdoc" (또는 다른 언어) 에러 :
--                         tree-sitter CLI + C 컴파일러가 없어 파서가 설치 안 된 경우.
--                         설치 후 nvim 에서 :TSInstall vimdoc vim query markdown 실행 → 재시작
--                         설치 여부 확인: :checkhealth nvim-treesitter
--   에러 메시지 다시 보기 : :messages        LSP 서버 로그 : :LspLog
--   플러그인만 다시 받기  : :Lazy sync
--   Mason 상태 확인       : :Mason (i 설치 / X 삭제 / u 업데이트)   :checkhealth mason
--   Mason 주소 변경 후 꼬임 : (williamboman → mason-org 이전 설정에서 올라온 경우)
--                         rm -rf ~/.local/share/nvim/lazy/mason* 후 nvim 재시작 → :Lazy sync
--   LSP 서버가 안 붙을 때 : :checkhealth vim.lsp   :LspInfo 대신 :lsp (0.12) 로 상태 확인
--   중간에 꼬였을 때 (강제 리셋, 위 1번 + lock 파일):
--      rm -f ~/.config/nvim/lazy-lock.json && rm -rf ~/.local/share/nvim ~/.local/state/nvim ~/.cache/nvim
-- ============================================================================
-- 0. 전체 활용법 (VS Code 습관 → Vim 습관)
-- ============================================================================
-- ■ "Leader"(리더 키)란?
--   커스텀 단축키가 기존 Vim 동작(d, y, g ...)과 충돌하지 않도록, "이 키를 먼저
--   누르면 그 다음은 내가 만든 단축키"라는 접두사 역할을 하는 키가 리더 키입니다.
--   이 설정에서는 vim.g.mapleader = " " (스페이스바)입니다.
--   <Space>ff = 스페이스 누르고 뗀 뒤 → f → f (순차 입력, 동시 입력 아님)
--   문서의 <leader> 는 전부 스페이스를 뜻합니다.
--   (vim.g.maplocalleader = "\\" 는 파일타입 전용 접두사로, 지금은 쓰지 않습니다)
--
-- ■ 파일 찾기 / 이동
--   <Space>ff     파일 이름 검색 (Telescope)        ← Ctrl+P
--   <Space>fg     프로젝트 전체 텍스트 검색         ← Ctrl+Shift+F
--   <Space>e      현재 파일 폴더를 oil로 열기       ← 사이드바 탐색기
--   -             oil 안에서 상위 폴더로 (일반 버퍼에서도 oil 열기)
--
-- ■ 파일 시스템 조작 (oil 버퍼에서)
--   이름 변경     글자 수정 후 :w
--   삭제          줄 삭제 후 :w
--   새 파일       빈 줄에 이름 적고 :w
--   새 폴더       빈 줄에 dirname/ 적고 :w
--   열기          <CR>
--   분할 열기     <C-s> (horizontal) / <C-v> (vertical)
--   닫기          <C-c> 또는 :bd
--
-- ■ 창(윈도우) 관리
--   Ctrl + h/j/k/l     창 이동 (일반 버퍼 + 터미널 모드 둘 다)
--   Alt  + h/j/k/l     창 이동 (Linux 전용. macOS는 Option 키 충돌로 제외)
--   +  / <leader>_     창 높이 늘리기 / 줄이기  ('-'는 oil 전용이라 분리)
--   <leader>+ / <leader>-   창 너비 늘리기 / 줄이기
--   새 분할 창은 항상 아래쪽 / 오른쪽에 열림
--
-- ■ 터미널
--   <C-t>         하단 터미널 토글
--
-- ■ 클립보드 / Undo
--   y / p 등      시스템 클립보드와 자동 공유 (clipboard=unnamedplus)
--                 (Debian은 xclip 또는 wl-clipboard 필요)
--   undofile      nvim을 껐다 켜도 undo 히스토리 유지
--
-- ■ Git
--   <Space>gg     Neogit (스테이징·커밋·푸시)
--   <Space>gd     Diffview 열기
--   <Space>gq     Diffview 닫기
--   ]h / [h       다음/이전 변경 hunk로 이동      (gitsigns)
--   <Space>hs     현재 hunk 스테이징
--   <Space>hu     현재 hunk 스테이징 취소
--   <Space>hp     현재 hunk diff 미리보기
--   <Space>hb     현재 줄 blame 보기
--
-- ■ 자동완성 (blink.cmp, preset = enter)
--   <CR>          선택한 항목 확정
--   <C-n>/<C-p>   (또는 ↑/↓) 다음/이전 항목
--   <C-Space>     메뉴 열기 / 이미 열려 있으면 문서 팝업 토글
--   <C-e>         메뉴 닫기
--   <Tab>/<S-Tab> 스니펫 안에서 다음/이전 위치로 점프
--   <C-k>         함수 시그니처 도움말 토글
--   함수 완성 확정 시 괄호 자동 추가 (blink의 auto_brackets)
--
-- ■ LSP / 진단 / 호버 / 리팩터 / 정의로 이동
--   gd / gD / gr / gi   정의 / 선언 / 참조 / 구현
--   K                   호버 문서 (한 번 더 누르면 팝업으로 포커스, q/<Esc>로 닫기)
--   <C-o> / <C-i>       점프 직전 위치로 / 다시 앞으로
--   Ctrl+좌클릭, 더블 좌클릭   정의로 이동 (macOS에서 Ctrl+클릭이 우클릭으로
--                              해석되면 더블클릭 사용)
--   <Space>rn           이름 변경
--   <Space>ca           코드 액션
--   <Space>fm           수동 포맷
--   <Space>th           인레이 힌트(타입/파라미터 이름 표시) 토글
--
--   ── 에러 / 워닝(진단) 확인 ──
--   <Space>d            현재 줄 진단 메시지를 팝업으로 (가장 자주 씀)
--   ]d / [d             다음 / 이전 진단으로 이동
--   <Space>xx / xX      Trouble: 전체 / 현재 버퍼 진단 리스트
--   <Space>xs / xl      Trouble: 심볼 / LSP 정의·참조 리스트
--   :messages  :LspLog  알림 히스토리 / LSP 서버 로그
--
-- ■ Go
--   LSP        gopls (Mason 자동 설치, 단 시스템에 go가 있어야 함)
--   저장 시    goimports → gofmt (import 정리 + 포맷)
--   들여쓰기   탭, 너비 4 (Go 관례)
--   추가 기능  인레이 힌트, staticcheck 분석, unusedparams 등 (gopls settings)
--
-- ■ Rust
--   LSP        rust-analyzer (Mason 자동 설치)
--   저장 시    rustfmt (rustup component add rustfmt 필요)
--   들여쓰기   스페이스 4
--   추가 기능  저장 시 clippy 검사, 인레이 힌트
--
-- ■ 편집 보조
--   <Space>n      No Neck Pain (집중 모드)
--   저장 시       Biome(JS/TS/JSON/HTML/CSS) / rustfmt / goimports+gofmt 자동 포맷
--   문법 하이라이트  treesitter가 파일 열릴 때 자동으로 켜짐
--
-- ■ 자동 설치 (Mason)
--   처음 켜면 ts_ls / html / cssls / jsonls / rust_analyzer / biome / gopls 와
--   goimports 를 백그라운드로 설치합니다. 상태 확인은 :Mason (i / X / u 키).
--   git, node, npm, go 는 미리 설치되어 있어야 합니다.
--   oxlint, tree-sitter CLI, rustfmt 는 수동 설치 대상입니다.
--
-- ■ 기타
--   :OxcLint  :ConformInfo  :Lazy
--
-- ============================================================================

local is_mac   = vim.fn.has("macunix") == 1
local is_linux = vim.fn.has("unix") == 1 and not is_mac

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "Neovim Setup" })
end

-- ============================================================================
-- 1. 필수 CLI 도구 체크
-- ============================================================================
-- git, node, npm: Mason이 동작하기 위한 전제 조건 (자동 설치 불가)
-- go            : Mason이 gopls / goimports를 `go install`로 설치하므로 필요
-- cargo/rustfmt : rustfmt는 rustup 컴포넌트라 Mason에 없음
-- oxlint, tree-sitter CLI: Mason 레지스트리에 없음
-- ============================================================================
-- Neovim 0.11 미만이면 vim.lsp.config 등이 없어 설정이 깨지므로 먼저 경고
if vim.fn.has("nvim-0.11") == 0 then
  notify("Neovim 0.11 이상이 필요합니다. 현재 버전이 낮아 일부 기능이 동작하지 않습니다.", vim.log.levels.ERROR)
end

local required_tools = {
  { name = "git",         cmd = "git",         important = true },
  { name = "node",        cmd = "node",        important = true },
  { name = "npm",         cmd = "npm",         important = true },
  { name = "go (gopls/goimports 설치에 필요)", cmd = "go",      important = false },
  { name = "rustfmt (rustup component add rustfmt)", cmd = "rustfmt", important = false },
  { name = "oxlint",      cmd = "oxlint",      important = false },
  { name = "tree-sitter CLI (파서 컴파일에 필요: npm install -g tree-sitter-cli)", cmd = "tree-sitter", important = true },
}

-- Linux 전용: 시스템 클립보드 연동 도구 확인
if is_linux then
  local has_clip = vim.fn.executable("xclip") == 1
    or vim.fn.executable("xsel") == 1
    or vim.fn.executable("wl-copy") == 1
  if not has_clip then
    table.insert(required_tools, { name = "xclip 또는 wl-clipboard (클립보드)", cmd = "xclip", important = false })
  end
end

local missing = {}
for _, tool in ipairs(required_tools) do
  if vim.fn.executable(tool.cmd) == 0 then
    table.insert(missing, tool)
  end
end

if #missing > 0 then
  notify("⚠️ 일부 도구가 설치되지 않았습니다:", vim.log.levels.WARN)
  for _, m in ipairs(missing) do
    notify(
      " • " .. m.name .. (m.important and " (필수)" or ""),
      m.important and vim.log.levels.ERROR or vim.log.levels.WARN
    )
  end
end

-- ============================================================================
-- 2. lazy.nvim (플러그인 매니저)
-- ============================================================================
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  notify("lazy.nvim 설치 중...")
  vim.fn.system({
    "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable", lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- ============================================================================
-- 3. 기본 에디터 옵션
-- ============================================================================

-- oil.nvim이 기본 파일 탐색기 역할을 하므로 내장 netrw는 끈다.
vim.g.loaded_netrw       = 1
vim.g.loaded_netrwPlugin = 1

vim.g.mapleader      = " "
vim.g.maplocalleader = "\\"

vim.opt.termguicolors  = true
vim.opt.tabstop        = 2
vim.opt.shiftwidth     = 2
vim.opt.expandtab      = true  -- 탭 → 스페이스 (Go는 아래 autocmd에서 예외 처리)
vim.opt.smartindent    = true
vim.opt.number         = true
vim.opt.relativenumber = true
vim.opt.cursorline     = true
vim.opt.hidden         = true
vim.opt.signcolumn     = "yes"
vim.opt.updatetime     = 250

vim.opt.mouse     = "a"            -- 모든 모드에서 마우스 사용
vim.opt.clipboard = "unnamedplus"  -- 시스템 클립보드 공유
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.undofile   = true          -- 영속 undo
vim.opt.ignorecase = true
vim.opt.smartcase  = true
vim.opt.scrolloff  = 8

vim.diagnostic.config({
  virtual_text = true,
  severity_sort = true,
  float = { border = "rounded", source = true },
})

-- 언어별 들여쓰기
--   Go   : 탭 문자, 너비 4 (gofmt 관례)
--   Rust : 스페이스 4 (rustfmt 관례)
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "go", "gomod", "gowork" },
  callback = function()
    vim.opt_local.expandtab   = false
    vim.opt_local.tabstop     = 4
    vim.opt_local.shiftwidth  = 4
    vim.opt_local.softtabstop = 4
  end,
})
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "rust" },
  callback = function()
    vim.opt_local.expandtab   = true
    vim.opt_local.tabstop     = 4
    vim.opt_local.shiftwidth  = 4
    vim.opt_local.softtabstop = 4
  end,
})

-- ============================================================================
-- 4. OS별 셸
-- ============================================================================
if is_mac then
  vim.opt.shell = "zsh"
elseif is_linux then
  vim.opt.shell = "bash"
end

-- ============================================================================
-- 5. 플러그인 목록 (lazy.nvim)
-- ============================================================================
require("lazy").setup({

  -- 테마
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000,
    config = function()
      vim.cmd("colorscheme tokyonight-storm")
    end,
  },

  -- --------------------------------------------------------------------------
  -- Mason: LSP 서버 / 포매터 자동 설치 (:Mason 에서 i / X / u)
  --
  -- 저장소 주소: williamboman/* → mason-org/* 로 이전됨 (이전 주소는 리다이렉트로
  -- 동작하지만 새 주소를 쓰는 것이 안전). mason.nvim 은 v2, mason-lspconfig 는 v2 계열.
  -- 요구 사항: Neovim 0.11+, nvim-lspconfig v2
  -- --------------------------------------------------------------------------
  {
    "mason-org/mason.nvim",
    lazy = false,
    priority = 900,
    opts = {},
  },

  -- mason-lspconfig (v2): ensure_installed 의 서버를 첫 실행 때 자동 설치
  --   - v2 에서 `automatic_installation` 옵션은 제거됨 (넣어도 의미 없음)
  --   - v2 의 `automatic_enable` 은 기본 true: Mason 으로 설치된 서버를 자동으로
  --     vim.lsp.enable 해줌. 이 설정은 아래 nvim-lspconfig 에서 서버를 "명시적으로"
  --     enable 하고(oxlint 처럼 일부러 제외하는 서버가 있으므로), :Mason 으로 우연히
  --     깔린 서버가 마음대로 붙는 것을 막기 위해 false 로 둔다.
  --     자동으로 붙게 하고 싶으면 true 로 바꾸면 된다.
  --   - ensure_installed 의 서버 이름은 nvim-lspconfig 의 이름(ts_ls, rust_analyzer ...)
  --   - nvim-lspconfig 가 먼저 로드돼 있어야 하므로 dependencies 에 포함
  --     (nvim-lspconfig 쪽은 이 플러그인에 의존하지 않아 순환 의존이 없음)
  {
    "mason-org/mason-lspconfig.nvim",
    dependencies = { "mason-org/mason.nvim", "neovim/nvim-lspconfig" },
    opts = {
      ensure_installed = { "ts_ls", "html", "cssls", "jsonls", "rust_analyzer", "biome", "gopls" },
      automatic_enable = false,
    },
  },

  -- mason-tool-installer: LSP가 아닌 CLI 도구 자동 설치
  --   goimports : Go import 정리 + 포맷 (conform에서 사용, 설치에 go 필요)
  -- rustfmt 는 rustup 컴포넌트라 Mason 레지스트리에 없음 → rustup 으로 설치
  -- (패키지 이름은 :Mason 에서 보이는 이름 / 새 도구는 이 목록에 이름만 추가)
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = { "mason-org/mason.nvim" },
    opts = {
      ensure_installed = { "goimports" },
    },
  },

  "nvim-lua/plenary.nvim",

  -- Telescope: 퍼지 찾기 (<Space>ff 파일 / <Space>fg live grep)
  -- preview.treesitter = false : nvim-treesitter main 브랜치에 없는
  -- 옛 API(ft_to_lang)를 telescope 미리보기가 호출해서 나는 에러를 피함
  {
    "nvim-telescope/telescope.nvim",
    tag = "0.1.8",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
      require("telescope").setup({
        defaults = {
          preview = {
            treesitter = false,
          },
        },
      })
    end,
  },

  -- Treesitter (main 브랜치): setup 함수가 없으므로
  -- FileType 때 vim.treesitter.start() 로 하이라이트를 직접 켠다.
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    build = ":TSUpdate",
    lazy = false,
    config = function()
      local ensure_installed = {
        "javascript", "typescript", "tsx",
        "html", "css", "json",
        "rust", "toml",
        "go", "gomod", "gowork",
        "lua",
        -- Neovim 자체가 쓰는 파서 (:help 태그 생성, 쿼리, 마크다운 등).
        -- lazy.nvim 이 helptags 를 만들 때 vimdoc 파서가 없으면 에러가 남
        "vim", "vimdoc", "query", "markdown", "markdown_inline", "c",
      }
      local ok, config = pcall(require, "nvim-treesitter.config")
      local already_installed = ok and config.get_installed() or {}
      local to_install = vim.iter(ensure_installed)
        :filter(function(p) return not vim.tbl_contains(already_installed, p) end)
        :totable()
      if #to_install > 0 then
        require("nvim-treesitter").install(to_install)
      end

      vim.api.nvim_create_autocmd("FileType", {
        pattern = {
          "javascript", "typescript", "typescriptreact", "javascriptreact",
          "html", "css", "json", "rust", "toml",
          "go", "gomod", "gowork", "lua",
        },
        callback = function()
          pcall(vim.treesitter.start)
        end,
      })
    end,
  },

  -- 터미널: <C-t> 로 하단 패널 토글
  "akinsho/toggleterm.nvim",

  -- 괄호 자동 쌍 (함수 완성 시 괄호는 blink의 auto_brackets 가 담당하므로
  -- cmp 연동 코드는 필요 없음)
  "windwp/nvim-autopairs",

  -- Git 사인 컬럼 + hunk 조작 (키맵은 6번 섹션)
  {
    "lewis6991/gitsigns.nvim",
    opts = {},
  },

  -- oil.nvim: 디렉토리를 버퍼처럼 편집
  {
    "stevearc/oil.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      require("oil").setup({
        default_file_explorer = true,
        columns = { "icon" },
        view_options = {
          show_hidden = true,
        },
        keymaps = {
          ["<CR>"] = "actions.select",
          ["<C-s>"] = { "actions.select", opts = { horizontal = true } },
          ["<C-v>"] = { "actions.select", opts = { vertical = true } },
          ["<C-t>"] = false, -- toggleterm과 충돌 방지
          ["-"] = "actions.parent",
          ["_"] = "actions.open_cwd",
          ["`"] = "actions.cd",
          ["~"] = { "actions.cd", opts = { scope = "tab" } },
          ["<C-c>"] = "actions.close",
          ["<C-l>"] = "actions.refresh",
          ["g."] = "actions.toggle_hidden",
          ["g?"] = "actions.show_help",
        },
        use_default_keymaps = false,
      })
    end,
  },

  -- No Neck Pain: 좌우 여백 (<Space>n)
  {
    "shortcuts/no-neck-pain.nvim",
    version = "*",
    opts = {
      width = 120,
      buffers = {
        left  = { enabled = true },
        right = { enabled = true },
      },
    },
  },

  -- Trouble: 진단·심볼·LSP 결과 리스트 UI
  {
    "folke/trouble.nvim",
    opts = {},
    cmd = "Trouble",
    keys = {
      { "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>",                        desc = "Diagnostics" },
      { "<leader>xX", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>",           desc = "Buffer Diagnostics" },
      { "<leader>xs", "<cmd>Trouble symbols toggle focus=false<cr>",                desc = "Symbols" },
      { "<leader>xl", "<cmd>Trouble lsp toggle focus=false win.position=right<cr>", desc = "LSP defs/refs" },
      { "<leader>xL", "<cmd>Trouble loclist toggle<cr>",                            desc = "Location List" },
      { "<leader>xQ", "<cmd>Trouble qflist toggle<cr>",                             desc = "Quickfix List" },
    },
  },

  -- Neogit + Diffview: 에디터 안 Git UI
  {
    "NeogitOrg/neogit",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "sindrets/diffview.nvim",
      "nvim-telescope/telescope.nvim",
    },
    config = true,
    keys = {
      { "<leader>gg", "<cmd>Neogit<cr>",        desc = "Neogit" },
      { "<leader>gd", "<cmd>DiffviewOpen<cr>",  desc = "Diffview Open" },
      { "<leader>gq", "<cmd>DiffviewClose<cr>", desc = "Diffview Close" },
    },
  },

  -- --------------------------------------------------------------------------
  -- blink.cmp: 자동완성 (nvim-cmp 계열 + LuaSnip 대체, 이것 하나만 사용)
  --   preset = "enter" : <CR> 로 확정 (VS Code와 비슷한 감각)
  --   스니펫 엔진은 내장 (friendly-snippets 로 기본 스니펫 제공)
  --   fuzzy.implementation = "prefer_rust" : Rust 라이브러리가 있으면 사용하고,
  --     없으면(빌드 실패 등) Lua 구현으로 자동 대체. Rust 빌드에는 cargo 가 필요
  --     (rustup 으로 설치, 새 터미널에서 nvim 실행). 재빌드: :Lazy → blink.cmp 에서 gb
  -- --------------------------------------------------------------------------
  {
    "saghen/blink.cmp",
    dependencies = {
      "saghen/blink.lib",
      "rafamadriz/friendly-snippets",
    },
    build = function()
      -- 빌드 실패 시 :Lazy 에서 gb 로 다시 빌드할 수 있음
      require("blink.cmp").build():pwait()
    end,

    ---@module 'blink.cmp'
    ---@type blink.cmp.Config
    opts = {
      keymap = { preset = "enter" },

      completion = {
        documentation = { auto_show = false }, -- <C-Space> 로 수동 토글
        accept = { auto_brackets = { enabled = true } }, -- 함수 확정 시 괄호 자동
      },

      signature = { enabled = true }, -- 함수 인자 입력 중 시그니처 도움말

      sources = { default = { "lsp", "path", "snippets", "buffer" } },

      -- "prefer_rust": Rust 라이브러리가 있으면 사용, 없으면 Lua 구현으로 자동 대체 (에러로 죽지 않음)
      fuzzy = { implementation = "prefer_rust" },
    },
  },

  -- --------------------------------------------------------------------------
  -- LSP (언어 서버)
  --   ts_ls / html / css / json / rust_analyzer / gopls / biome / (oxlint)
  -- --------------------------------------------------------------------------
  {
    "neovim/nvim-lspconfig",
    -- blink.cmp 가 먼저 로드돼야 capabilities 를 받을 수 있고,
    -- mason 이 먼저 로드돼야 설치된 서버 실행파일이 PATH 에 잡힌다.
    -- (mason-lspconfig 는 이 플러그인에 의존하는 쪽이라 여기서는 넣지 않음)
    dependencies = { "saghen/blink.cmp", "mason-org/mason.nvim" },
    config = function()
      local servers = { "ts_ls", "html", "cssls", "jsonls" }

      -- blink.cmp 의 확장 capabilities (스니펫, 자동 import 등)를 서버에 전달
      local capabilities = require("blink.cmp").get_lsp_capabilities()

      for _, server in ipairs(servers) do
        vim.lsp.config(server, { capabilities = capabilities })
      end

      -- ts_ls 자체 포맷 끄기 (포맷은 conform → biome 이 전담)
      vim.lsp.config("ts_ls", {
        capabilities = vim.tbl_deep_extend("force", capabilities, {
          documentFormattingProvider = false,
          documentRangeFormattingProvider = false,
        }),
      })

      -- ── Rust ───────────────────────────────────────────────────────────────
      -- 저장 시 cargo check 대신 clippy 로 검사해서 더 많은 린트를 보여줌
      -- (포맷은 conform → rustfmt)
      vim.lsp.config("rust_analyzer", {
        capabilities = capabilities,
        settings = {
          ["rust-analyzer"] = {
            check = { command = "clippy" },
            cargo = { allFeatures = true },
            inlayHints = {
              parameterHints = { enable = true },
              typeHints = { enable = true },
              chainingHints = { enable = true },
            },
          },
        },
      })

      -- ── Go ─────────────────────────────────────────────────────────────────
      -- gofumpt 는 켜지 않음 (포맷은 conform → goimports + gofmt)
      -- staticcheck / unusedparams 등으로 진단 강화, 인레이 힌트 활성화
      vim.lsp.config("gopls", {
        capabilities = capabilities,
        settings = {
          gopls = {
            staticcheck = true,
            usePlaceholders = true,   -- 함수 완성 시 인자 자리표시자 삽입
            completeUnimported = true, -- import 안 된 패키지도 완성 후보로
            analyses = {
              unusedparams = true,
              unusedwrite = true,
              shadow = false,
            },
            hints = {
              assignVariableTypes = true,
              compositeLiteralFields = true,
              compositeLiteralTypes = true,
              constantValues = true,
              functionTypeParameters = true,
              parameterNames = true,
              rangeVariableTypes = true,
            },
          },
        },
      })

      -- biome 은 mason-lspconfig ensure_installed 로 자동 설치됨 (활성화는 아래 vim.lsp.enable)
      vim.lsp.config("biome", { cmd = { "biome", "lsp-proxy" }, capabilities = capabilities })

      -- oxlint 는 진단 capability 를 끔 (biome 과 진단 중복 방지), :OxcLint 로 수동 실행
      if vim.fn.executable("oxlint") == 1 then
        vim.lsp.config("oxlint", {
          capabilities = vim.tbl_deep_extend("force", capabilities, {
            textDocument = { diagnostic = vim.NIL },
          }),
          settings = { run = "onSave" },
        })
      end

      vim.lsp.enable(servers)
      vim.lsp.enable({ "rust_analyzer", "gopls", "biome" })
      if vim.fn.executable("oxlint") == 1 then vim.lsp.enable("oxlint") end

      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
        callback = function(ev)
          local opts = { buffer = ev.buf, silent = true }

          vim.keymap.set("n", "gd", vim.lsp.buf.definition,
            vim.tbl_extend("force", opts, { desc = "정의로 이동" }))
          vim.keymap.set("n", "gD", vim.lsp.buf.declaration,
            vim.tbl_extend("force", opts, { desc = "선언으로 이동" }))
          vim.keymap.set("n", "gr", vim.lsp.buf.references,
            vim.tbl_extend("force", opts, { desc = "참조 찾기" }))
          vim.keymap.set("n", "gi", vim.lsp.buf.implementation,
            vim.tbl_extend("force", opts, { desc = "구현으로 이동" }))
          vim.keymap.set("n", "K",  vim.lsp.buf.hover,
            vim.tbl_extend("force", opts, { desc = "호버 문서 보기" }))

          vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename,
            vim.tbl_extend("force", opts, { desc = "이름 변경" }))
          vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action,
            vim.tbl_extend("force", opts, { desc = "코드 액션" }))
          vim.keymap.set("n", "<leader>fm", function()
            require("conform").format({
              async = true,
              lsp_fallback = true,
            })
          end, vim.tbl_extend("force", opts, { desc = "수동 포맷" }))

          -- 인레이 힌트 토글 (Go/Rust 에서 특히 유용)
          vim.keymap.set("n", "<leader>th", function()
            vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf }), { bufnr = ev.buf })
          end, vim.tbl_extend("force", opts, { desc = "인레이 힌트 토글" }))

          -- 서버가 인레이 힌트를 지원하면 기본으로 켠다
          local client = vim.lsp.get_client_by_id(ev.data.client_id)
          if client and client:supports_method("textDocument/inlayHint") then
            vim.lsp.inlay_hint.enable(true, { bufnr = ev.buf })
          end

          -- 마우스 클릭으로 정의 이동 (VS Code 의 Ctrl+클릭 습관)
          -- 일반 좌클릭은 Vim 기본 동작 유지
          vim.keymap.set("n", "<C-LeftMouse>", function()
            vim.cmd("normal! " .. vim.keycode("<LeftMouse>"))
            vim.lsp.buf.definition()
          end, vim.tbl_extend("force", opts, { desc = "Ctrl+클릭: 정의로 이동" }))

          vim.keymap.set("n", "<2-LeftMouse>", function()
            vim.lsp.buf.definition()
          end, vim.tbl_extend("force", opts, { desc = "더블클릭: 정의로 이동" }))

          -- 진단 키맵
          vim.keymap.set("n", "<leader>d", vim.diagnostic.open_float,
            vim.tbl_extend("force", opts, { desc = "현재 줄 진단 보기" }))
          vim.keymap.set("n", "]d", function() vim.diagnostic.jump({ count = 1 }) end,
            vim.tbl_extend("force", opts, { desc = "다음 진단으로 이동" }))
          vim.keymap.set("n", "[d", function() vim.diagnostic.jump({ count = -1 }) end,
            vim.tbl_extend("force", opts, { desc = "이전 진단으로 이동" }))
        end,
      })
    end,
  },

  -- --------------------------------------------------------------------------
  -- conform: 저장 시 포맷
  --   JS/TS/JSON/HTML/CSS → biome
  --   Rust → rustfmt
  --   Go   → goimports (import 정리) 후 gofmt  (리스트 안 순서대로 순차 실행)
  -- --------------------------------------------------------------------------
  {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = { "ConformInfo" },
    opts = {
      formatters_by_ft = {
        javascript      = { "biome" },
        typescript      = { "biome" },
        javascriptreact = { "biome" },
        typescriptreact = { "biome" },
        json            = { "biome" },
        html            = { "biome" },
        css             = { "biome" },
        rust            = { "rustfmt" },
        go              = { "goimports", "gofmt" },
      },
      format_on_save = {
        timeout_ms = 3000,
        lsp_fallback = true,
      },
    },
  },
})


-- ============================================================================
-- 6. 플러그인 즉시 초기화 + 검색 키
-- ============================================================================
require("nvim-autopairs").setup()

require("toggleterm").setup({
  size = 12,
  open_mapping = [[<C-t>]],
  direction = "horizontal",
  start_in_insert = true,
})

local builtin = require("telescope.builtin")
vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Find files" })
vim.keymap.set("n", "<leader>fg", builtin.live_grep,  { desc = "Live grep" })

-- gitsigns 키맵 (hunk 단위 stage/undo/preview/blame)
do
  local gitsigns = require("gitsigns")
  vim.keymap.set("n", "]h", gitsigns.next_hunk, { desc = "다음 git hunk" })
  vim.keymap.set("n", "[h", gitsigns.prev_hunk, { desc = "이전 git hunk" })
  vim.keymap.set("n", "<leader>hs", gitsigns.stage_hunk,      { desc = "hunk 스테이징" })
  vim.keymap.set("n", "<leader>hu", gitsigns.undo_stage_hunk, { desc = "hunk 스테이징 취소" })
  vim.keymap.set("n", "<leader>hp", gitsigns.preview_hunk,    { desc = "hunk 미리보기" })
  vim.keymap.set("n", "<leader>hb", function()
    gitsigns.blame_line({ full = true })
  end, { desc = "현재 줄 blame" })
end

-- ============================================================================
-- 7. oil 키맵 (파일 탐색)
-- ============================================================================
-- ⚠️ 이 전역 "-" 매핑을 섹션 8에서 덮어쓰지 않도록 주의
--    (그래서 섹션 8의 높이 줄이기는 <leader>_ 를 사용)
vim.keymap.set("n", "<leader>e", function()
  require("oil").open()
end, { desc = "Open oil (file explorer)" })

vim.keymap.set("n", "-", function()
  require("oil").open()
end, { desc = "Open oil (parent-friendly)" })

-- ============================================================================
-- 8. 창 이동 / 크기 (OS 분기)
-- ============================================================================
vim.keymap.set("n", "<C-h>", "<C-w>h", { desc = "창 ←" })
vim.keymap.set("n", "<C-j>", "<C-w>j", { desc = "창 ↓" })
vim.keymap.set("n", "<C-k>", "<C-w>k", { desc = "창 ↑" })
vim.keymap.set("n", "<C-l>", "<C-w>l", { desc = "창 →" })

-- 터미널 모드에서도 Ctrl+hjkl 로 창 이동
-- (터미널 모드의 <C-h> 등은 셸로 전달되므로 <C-\><C-n> 으로 빠져나온 뒤 <C-w> 이동)
local term_opts = { silent = true }
vim.keymap.set("t", "<C-h>", [[<C-\><C-n><C-w>h]], term_opts)
vim.keymap.set("t", "<C-j>", [[<C-\><C-n><C-w>j]], term_opts)
vim.keymap.set("t", "<C-k>", [[<C-\><C-n><C-w>k]], term_opts)
vim.keymap.set("t", "<C-l>", [[<C-\><C-n><C-w>l]], term_opts)

-- 크기 조절 ("-" 는 oil 전용이라 재사용하지 않음)
vim.keymap.set("n", "+",         "<C-w>+", { desc = "높이 +" })
vim.keymap.set("n", "<leader>+", "<C-w>>", { desc = "너비 +" })
vim.keymap.set("n", "<leader>-", "<C-w><", { desc = "너비 -" })
vim.keymap.set("n", "<leader>_", "<C-w>-", { desc = "높이 - (대안)" })

-- Linux 전용: Alt + hjkl 창 이동 (일반 + 터미널 모드)
if is_linux then
  vim.keymap.set("n", "<A-h>", "<C-w>h", { desc = "창 ← Alt" })
  vim.keymap.set("n", "<A-j>", "<C-w>j", { desc = "창 ↓ Alt" })
  vim.keymap.set("n", "<A-k>", "<C-w>k", { desc = "창 ↑ Alt" })
  vim.keymap.set("n", "<A-l>", "<C-w>l", { desc = "창 → Alt" })

  vim.keymap.set("t", "<A-h>", [[<C-\><C-n><C-w>h]], term_opts)
  vim.keymap.set("t", "<A-j>", [[<C-\><C-n><C-w>j]], term_opts)
  vim.keymap.set("t", "<A-k>", [[<C-\><C-n><C-w>k]], term_opts)
  vim.keymap.set("t", "<A-l>", [[<C-\><C-n><C-w>l]], term_opts)
end
-- macOS: Option 키 충돌 때문에 Ctrl만 사용.
-- WezTerm에서 Option을 Meta로 쓰려면 wezterm.lua:
--   config.send_composed_key_when_left_alt_is_pressed = false
--   config.send_composed_key_when_right_alt_is_pressed = false

-- ============================================================================
-- 9. 집중 모드
-- ============================================================================
vim.keymap.set("n", "<leader>n", ":NoNeckPain<CR>", {
  silent = true,
  desc = "No Neck Pain",
})

-- ============================================================================
-- 10. oxlint 수동 실행
-- ============================================================================
vim.api.nvim_create_user_command("OxcLint", function()
  if vim.fn.executable("oxlint") == 1 then
    local file = vim.fn.expand("%")
    vim.fn.jobstart({ "oxlint", file }, {
      stdout_buffered = true,
      on_stdout = function(_, data)
        if data then
          vim.notify(table.concat(data, "\n"))
        end
      end,
    })
  else
    notify("oxlint이 설치되지 않았습니다. (npm install -g oxlint)", vim.log.levels.WARN)
  end
end, {})

notify("✅ 설정 로드 완료 (oil + blink.cmp + Go/Rust LSP)", vim.log.levels.INFO)


-- ============================================================================
-- 📦 사전 설치
-- ============================================================================
-- git / node / npm / go 는 Mason이 동작하거나 gopls·goimports를 설치하기 위한
-- 전제 조건이라 미리 설치해야 합니다. (LSP 서버와 goimports는 Mason이 자동 설치)
--
--   macOS (Homebrew):
--     brew install neovim git node go rustup tree-sitter-cli
--     rustup-init                       # Rust 툴체인 설치
--     rustup component add rustfmt clippy
--
--   Debian / Ubuntu:
--     sudo apt update && sudo apt install -y git nodejs npm golang-go curl build-essential xclip
--     curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
--     rustup component add rustfmt clippy
--     (neovim 은 apt 버전이 0.11 미만이면 GitHub releases 의 최신 버전을 설치하세요.
--      apt의 nodejs / golang-go 도 버전이 낮을 수 있습니다. gopls가 요구하는
--      Go 버전보다 낮으면 https://go.dev/dl/ 에서 최신 Go를 설치하세요)
--
--   설치 후 새 터미널을 열어 PATH 를 반영하고 확인:
--     nvim --version | head -1 && git --version && node -v && go version && cargo --version
--
--   Debian 클립보드 (택1, clipboard=unnamedplus 용):
--     X11     : sudo apt install -y xclip
--     Wayland : sudo apt install -y wl-clipboard
--
--   tree-sitter CLI (필수) — nvim-treesitter main 브랜치가 파서를 컴파일할 때 사용.
--     없으면 파서가 설치되지 않아 "No parser for language ..." 에러가 납니다.
--     (C 컴파일러도 필요: macOS 는 xcode-select --install, Debian 은 build-essential)
--     macOS : brew install tree-sitter-cli   (위 brew 명령에 이미 포함)
--     Debian: sudo npm install -g tree-sitter-cli
--             (또는 cargo install --locked tree-sitter-cli)
--
--   (선택) oxlint — Mason 레지스트리에 없음:
--     npm install -g oxlint
--
-- Go 사용 시 PATH 에 $(go env GOPATH)/bin 이 있어야 gopls/goimports 를 찾습니다.
-- (Mason 은 자체 bin 경로를 nvim 의 PATH 에 추가하므로 보통 문제없음)
-- ============================================================================