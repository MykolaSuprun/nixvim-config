{lib, ...}: let
  # Hoisted to avoid Nix treesitter parser confusion when __raw sits inside
  # a heterogeneous list alongside bare strings (breaks editor highlighting).
  macroRecordingComponent = {
    __raw = ''
      function()
        local recording_register = vim.fn.reg_recording()
        if recording_register == "" then
          return ""
        else
          return "Recording @" .. recording_register
        end
      end
    '';
  };

  # sidekick.nvim CLI status — shows the active CLI tool name(s).
  # Uses sidekick.status.cli() (the copilot LSP status requires copilot,
  # which is intentionally disabled). Guarded by pcall.
  sidekickStatusComponent = {
    __raw = ''
      function()
        local ok, status = pcall(require, "sidekick.status")
        if not ok then return "" end
        local ok2, sessions = pcall(status.cli)
        if not ok2 or not sessions or #sessions == 0 then return "" end
        local tools = {}
        for _, s in ipairs(sessions) do
          tools[#tools + 1] = s.tool
        end
        return "󰚩 " .. table.concat(tools, ", ")
      end
    '';
  };
in {
  colorschemes = {
    # base16 disabled: catppuccin owns theming (autoload below) and
    # $STYLIX_COLORSCHEME in extraConfigLuaPost is the override path.
    base16 = {
      enable = false;
    };
    catppuccin = {
      enable = true;
      autoLoad = true;
      settings = {
        flavour = lib.mkDefault "latte";
        transparent_background.__raw = ''(vim.env.HC_TERMINAL_ID or "") ~= ""'';
        custom_highlights.__raw = ''
          function(colors)
            local accent = colors.mauve
            if type(vim.g.hcv_theme) == "table" and type(vim.g.hcv_theme.accent_hex) == "string" and vim.g.hcv_theme.accent_hex:match("^#%x%x%x%x%x%x$") then
              accent = vim.g.hcv_theme.accent_hex
            end
            return {
              WinSeparator = { fg = colors.surface2 },
              FloatBorder = { fg = colors.overlay1 },
              FloatTitle = { fg = accent, style = { "bold" } },
              ColorfulWinSep = { fg = accent },
            }
          end
        '';
        # Only integrations for plugins this config actually ships (no cmp,
        # fzf-lua, nvim-notify, telescope or headlines).
        integrations = {
          blink_cmp = true; # catppuccin 2.x name; plain `blink` is ignored
          colorful_winsep = true;
          gitsigns = true;
          bufferline = true;
          illuminate = true;
          flash = true;
          treesitter = true;
          treesitter_context = true;
          harpoon = true;
          noice = true;
          render_markdown = true;
          aerial = true;
          neotest = true;
          diffview = true;
          lsp_trouble = true;
          grug_far = true;
          snacks = {
            enabled = true;
            indent_scope_color = "mauve";
          };
          dap = true;
          dap_ui = true;
          semantic_tokens = true;
          native_lsp = {
            enabled = true;
            underlines = {
              errors = ["undercurl"];
              hints = ["undercurl"];
              warnings = ["undercurl"];
              information = ["undercurl"];
            };
          };
          window_picker = true;
          mini = true;
          which_key = true;
          markdown = true;
          overseer = true;
        };
      };
    };
  };
  plugins = {
    nui.enable = true;
    # web-devicons is declared in ../shared/plugins.nix

    bufferline = {
      enable = true;
      settings = {
        options = {
          # Use tabs only (not buffers)
          mode = "tabs";

          separator_style = "slant";

          # Tab behavior
          always_show_bufferline = true;
          show_buffer_close_icons = false;
          show_close_icon = true;
          show_tab_indicators = true;
          show_duplicate_prefix = false;

          # Tab sizing and naming
          tab_size = 22;
          max_name_length = 20;
          truncate_names = true;

          # Visual enhancements
          color_icons = true;

          # Custom icon handling for better theme integration
          get_element_icon = {
            __raw = ''
              function(element)
                local icon, hl = require('nvim-web-devicons').get_icon_by_filetype(element.filetype, { default = false })
                return icon, hl
              end
            '';
          };

          # File explorer offset — the snacks explorer sidebar (<leader>E).
          offsets = [
            {
              filetype = "snacks_layout_box";
              text = "󰉋 File Explorer";
              text_align = "center";
              separator = true;
            }
          ];

          # Hover behavior
          hover = {
            enabled = true;
            delay = 200;
            reveal = ["close"];
          };

          # Sort tabs by extension for better organization
          # sort_by = "insert_at_end";

          # Give every tab the same width (tab_size), regardless of name length.
          enforce_regular_tabs = true;

          # Configure tab creation behavior
          right_mouse_command = "tabnew %f";
        };
      };
    };

    which-key = {
      enable = true;
      settings = {
        notify = true;
        preset = "helix";
        show_help = true;
        show_keys = true;
      };
    };
    lualine = {
      enable = true;
      lazyLoad = {
        settings = {
          event = ["BufEnter"];
        };
      };
      settings = {
        options = {
          theme = "auto";
          component_separators = {
            left = "";
            right = "";
          };
          section_separators = {
            left = "";
            right = "";
          };
        };
        sections = {
          lualine_a = ["mode"];
          lualine_b = ["branch" "diff" "diagnostics"];
          lualine_c = ["filename" "lsp_status"];
          lualine_x = [
            macroRecordingComponent
            sidekickStatusComponent
            "encoding"
            "fileformat"
            "filetype"
          ];
          lualine_y = ["progress"];
          lualine_z = ["location"];
        };
      };
    };
  };

  # Truecolor: Neovim (0.10+) detects terminal truecolor support itself; the
  # former $COLORTERM gate fell back to habamax over ssh/tmux/docker, where
  # COLORTERM is usually not forwarded even though truecolor works.
  # Macro recording state is shown by the lualine component above and by
  # noice's mode message — no extra notification (the old one never closed).
  extraConfigLuaPost = ''
    local in_hcv = (vim.env.HC_TERMINAL_ID or "") ~= ""

    local function apply_hcv_surface_sync(state)
      if type(state) ~= "table" then
        return
      end
      if state.polarity == "light" or state.polarity == "dark" then
        pcall(function()
          vim.o.background = state.polarity
        end)
      end
      local target
      if type(state.theme) == "string" and state.theme:match("^catppuccin%-[a-z]+$") then
        target = state.theme
      elseif state.polarity == "light" then
        target = "catppuccin-latte"
      elseif state.polarity == "dark" then
        target = "catppuccin-mocha"
      end
      if target and vim.g.colors_name ~= target then
        pcall(vim.cmd.colorscheme, target)
      end
      if in_hcv then
        for _, grp in ipairs({ "Normal", "NormalNC", "SignColumn", "FoldColumn", "EndOfBuffer", "LineNr", "WinBar", "WinBarNC", "StatusLineNC" }) do
          local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = grp, link = false })
          if ok and type(hl) == "table" then
            hl.bg = nil
            hl.ctermbg = nil
            pcall(vim.api.nvim_set_hl, 0, grp, hl)
          end
        end
      end
      if type(state.accent_hex) == "string" and state.accent_hex:match("^#%x%x%x%x%x%x$") then
        for _, grp in ipairs({ "FloatTitle", "CursorLineNr", "ColorfulWinSep", "SnacksIndentScope" }) do
          local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = grp, link = false })
          if ok and type(hl) == "table" then
            hl.fg = state.accent_hex
            pcall(vim.api.nvim_set_hl, 0, grp, hl)
          end
        end
      end
    end

    -- Inside hcv, prefer live runtime theme.json over login-time $STYLIX_COLORSCHEME
    -- so switching hcv light/dark themes stays synchronized with Neovim.
    local synced_from_hcv = false
    if in_hcv then
      local runtime_dir = vim.env.XDG_RUNTIME_DIR
      local theme_file = runtime_dir and (runtime_dir .. "/hcv/theme.json") or nil
      if theme_file and vim.uv.fs_stat(theme_file) then
        local ok_read, lines = pcall(vim.fn.readfile, theme_file)
        if ok_read and type(lines) == "table" then
          local ok_dec, data = pcall(vim.json.decode, table.concat(lines, "\n"))
          if ok_dec and type(data) == "table" then
            vim.g.hcv_theme = data
            apply_hcv_surface_sync(data)
            synced_from_hcv = true
          end
        end
      end
      local hcv_group = vim.api.nvim_create_augroup("NixvimHcvThemeSync", { clear = true })
      vim.api.nvim_create_autocmd("User", {
        group = hcv_group,
        pattern = "HcvThemeChanged",
        callback = function()
          apply_hcv_surface_sync(vim.g.hcv_theme)
        end,
      })
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = hcv_group,
        pattern = "*",
        callback = function()
          if type(vim.g.hcv_theme) == "table" then
            -- Re-apply transparent pane surface & accent after manual colorscheme changes.
            local s = vim.g.hcv_theme
            for _, grp in ipairs({ "Normal", "NormalNC", "SignColumn", "FoldColumn", "EndOfBuffer", "LineNr", "WinBar", "WinBarNC", "StatusLineNC" }) do
              local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = grp, link = false })
              if ok and type(hl) == "table" then
                hl.bg = nil
                hl.ctermbg = nil
                pcall(vim.api.nvim_set_hl, 0, grp, hl)
              end
            end
            if type(s.accent_hex) == "string" and s.accent_hex:match("^#%x%x%x%x%x%x$") then
              for _, grp in ipairs({ "FloatTitle", "CursorLineNr", "ColorfulWinSep", "SnacksIndentScope" }) do
                local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = grp, link = false })
                if ok and type(hl) == "table" then
                  hl.fg = s.accent_hex
                  pcall(vim.api.nvim_set_hl, 0, grp, hl)
                end
              end
            end
          end
        end,
      })
    end

    -- Outside hcv (or before theme.json exists): honor $STYLIX_COLORSCHEME override.
    if not synced_from_hcv then
      local local_colorscheme = vim.env.STYLIX_COLORSCHEME
      if local_colorscheme and local_colorscheme ~= "" then
        pcall(vim.cmd.colorscheme, local_colorscheme)
      end
    end

    -- Refresh lualine's recording component immediately on start/stop.
    vim.api.nvim_create_autocmd({ "RecordingEnter", "RecordingLeave" }, {
      group = vim.api.nvim_create_augroup("MacroRecording", { clear = true }),
      callback = function()
        vim.schedule(function()
          vim.cmd("redrawstatus")
        end)
      end,
    })
  '';
}
