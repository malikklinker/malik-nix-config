{ userPkgs, ... }:
let
  pkgs = userPkgs;
  upstream = pkgs.fetchurl {
    url = "https://api.zed.dev/extensions/zig/0.4.2/download";
    hash = "sha256-ltaeerSYqxBUdlxsJYgks9Tg+EWbqbxu6j7A28Dkp7c=";
    name = "zed-zig-0.4.2.tar.gz";
  };
  extension = pkgs.runCommand "zed-zig-0.4.2" { } ''
    mkdir -p "$out"
    tar -xzf ${upstream} -C "$out"
  '';
in
{
  programs.zed-editor = {
    extraPackages = with pkgs; [
      zig
      zls
    ];
    userSettings = {
      auto_update_extensions.zig = false;
      lsp.zls = {
        binary = {
          path = "${pkgs.zls}/bin/zls";
          arguments = [ ];
        };
        initialization_options = {
          zig_exe_path = "${pkgs.zig}/bin/zig";
          zig_lib_path = "${pkgs.zig}/lib/zig";
          inlay_hints_show_variable_type_hints = true;
          inlay_hints_show_struct_literal_field_type = true;
          inlay_hints_show_parameter_name = true;
          inlay_hints_show_builtin = true;
          inlay_hints_exclude_single_argument = true;
          inlay_hints_hide_redundant_param_names = true;
          inlay_hints_hide_redundant_param_names_last_token = true;
        };
      };
      languages.Zig = {
        language_servers = [ "zls" ];
        formatter = "language_server";
        format_on_save = "on";
        tab_size = 4;
        hard_tabs = false;
        preferred_line_length = 100;
      };
    };
    userTasks = [
      {
        label = "Zig: Build";
        command = "zig";
        args = [ "build" ];
        cwd = "$ZED_WORKTREE_ROOT";
        save = "all";
        reveal = "always";
      }
      {
        label = "Zig: Build & Run";
        command = "zig";
        args = [ "build" "run" ];
        cwd = "$ZED_WORKTREE_ROOT";
        save = "all";
        reveal = "always";
      }
      {
        label = "Zig: Build & Test";
        command = "zig";
        args = [ "build" "test" ];
        cwd = "$ZED_WORKTREE_ROOT";
        save = "all";
        reveal = "always";
      }
      {
        label = "Zig: Build (ReleaseSafe)";
        command = "zig";
        args = [ "build" "-Doptimize=ReleaseSafe" ];
        cwd = "$ZED_WORKTREE_ROOT";
        save = "all";
        reveal = "always";
      }
      {
        label = "Zig: Build (ReleaseFast)";
        command = "zig";
        args = [ "build" "-Doptimize=ReleaseFast" ];
        cwd = "$ZED_WORKTREE_ROOT";
        save = "all";
        reveal = "always";
      }
      {
        label = "Zig: Run current file";
        command = "zig";
        args = [ "run" "$ZED_FILE" ];
        cwd = "$ZED_WORKTREE_ROOT";
        save = "current";
        reveal = "always";
      }
      {
        label = "Zig: Test current file";
        command = "zig";
        args = [ "test" "$ZED_FILE" ];
        cwd = "$ZED_WORKTREE_ROOT";
        save = "current";
        reveal = "always";
      }
    ];
  };

  xdg.dataFile."zed/extensions/installed/zig".source = extension;
  xdg.configFile."zed/snippets/zig.json".source = ./snippets/zig.json;
}
