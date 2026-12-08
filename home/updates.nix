{
  config,
  lib,
  pkgs,
  userPkgs,
  ...
}:
let
  cfg = config.osUpdate;
  flakeDir = "${config.home.homeDirectory}/malik-nix-config";
  host = cfg.host;

  osUpdate = pkgs.writeShellApplication {
    name = "os-update";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.git
      pkgs.nh
      pkgs.systemd
      pkgs.util-linux
      (if cfg.terminal == "ghostty" then userPkgs.ghostty else userPkgs.kitty)
    ];
    text = ''
      flake_dir=${pkgs.lib.escapeShellArg flakeDir}
      host=${pkgs.lib.escapeShellArg host}
      state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/os-update"

      in_window=0
      force_window=0
      args=()
      for arg in "$@"; do
        case "$arg" in
          --window) force_window=1 ;;
          --in-window) in_window=1 ;;
          *) args+=("$arg") ;;
        esac
      done

      if (( force_window )) || [[ ! -t 0 || ! -t 1 ]]; then
        ${
          if cfg.terminal == "ghostty" then
            ''exec ghostty --class=os-update --title="OS Updates" -e "$0" --in-window "''${args[@]}"''
          else
            ''exec kitty --class os-update --title "OS Updates" -- "$0" --in-window "''${args[@]}"''
        }
      fi

      bold=$'\033[1m'
      dim=$'\033[2m'
      accent=$'\033[1;35m'
      blue=$'\033[34m'
      green=$'\033[32m'
      yellow=$'\033[33m'
      red=$'\033[31m'
      reset=$'\033[0m'

      pause_if_window() {
        if (( in_window )); then
          printf '\n%sPress Enter to close…%s' "$dim" "$reset"
          read -r _ || true
        fi
      }

      lock_backup=""
      # shellcheck disable=SC2329
      cleanup() {
        if [[ -n "$lock_backup" && -f "$lock_backup" ]]; then
          cp -- "$lock_backup" "$flake_dir/flake.lock"
          rm -f -- "$lock_backup"
          printf '\n%sRestored previous flake.lock.%s\n' "$yellow" "$reset"
        fi
      }
      trap cleanup EXIT INT TERM

      prompt_reboot() {
        local booted target answer
        booted=$(readlink -f /run/booted-system || true)
        target=$(readlink -f /nix/var/nix/profiles/system || true)
        if [[ -n "$booted" && -n "$target" && "$booted" != "$target" ]]; then
          printf '\n%sInstalled for the next boot.%s Restart now? [y/N]: ' "$green" "$reset"
          read -r answer || true
          if [[ "$answer" =~ ^[Yy]$ ]]; then
            systemctl reboot
          fi
        fi
      }

      run_update() {
        printf '\n%sUpdating flake inputs and building for next boot…%s\n\n' "$blue" "$reset"
        lock_backup=$(mktemp)
        cp -- "$flake_dir/flake.lock" "$lock_backup"
        if nh os boot --ask --update --hostname "$host" "$flake_dir"; then
          rm -f -- "$lock_backup"
          lock_backup=""
          prompt_reboot
        else
          return 1
        fi
      }

      run_boot() {
        printf '\n%sBuilding local changes for next boot…%s\n\n' "$blue" "$reset"
        nh os boot --ask --hostname "$host" "$flake_dir"
        prompt_reboot
      }

      run_switch() {
        printf '\n%sBuilding and switching live…%s\n\n' "$blue" "$reset"
        nh os switch --ask --hostname "$host" "$flake_dir"
      }

      run_clean() {
        printf '\n%sCleaning old NixOS generations…%s\n\n' "$blue" "$reset"
        nh clean all --keep 5 --ask
      }

      usage() {
        printf 'Usage: os-update [update|boot|switch|clean|--window]\n'
      }

      mkdir -p "$state_dir"
      exec 9>"$state_dir/os-update.lock"
      if ! flock -n 9; then
        printf '%sAnother os-update session is already running.%s\n' "$red" "$reset" >&2
        pause_if_window
        exit 1
      fi

      cmd="''${args[0]:-}"
      if [[ -z "$cmd" ]]; then
        printf '%sOS Updates%s  %s(%s — %s)%s\n' "$accent" "$reset" "$dim" "$host" "$flake_dir" "$reset"
        printf '%s────────────────────────────────────────────────────%s\n' "$dim" "$reset"

        untracked=$(git -C "$flake_dir" ls-files --others --exclude-standard 2>/dev/null | wc -l || echo 0)
        if (( untracked > 0 )); then
          printf '%sNote:%s %s untracked file(s) in git (stage with git add -N to include).\n' "$yellow" "$reset" "$untracked"
        fi

        printf '\n'
        printf '  %s1)%s Update OS          %sRefresh flake inputs & install for next boot%s\n' "$bold" "$reset" "$dim" "$reset"
        printf '  %s2)%s Apply local        %sBuild current checkout for next boot%s\n' "$bold" "$reset" "$dim" "$reset"
        printf '  %s3)%s Switch live        %sApply local changes immediately%s\n' "$bold" "$reset" "$dim" "$reset"
        printf '  %s4)%s Clean generations  %sPrune old generations (keep 5)%s\n' "$bold" "$reset" "$dim" "$reset"
        printf '  %sq)%s Quit\n\n' "$bold" "$reset"
        printf 'Choose [1-4, q]: '
        read -r choice || exit 0
        case "$choice" in
          1) cmd="update" ;;
          2) cmd="boot" ;;
          3) cmd="switch" ;;
          4) cmd="clean" ;;
          q|Q|"") exit 0 ;;
          *)
            printf '%sUnknown option: %s%s\n' "$red" "$choice" "$reset" >&2
            pause_if_window
            exit 2
            ;;
        esac
      fi

      status=0
      case "$cmd" in
        update) run_update || status=$? ;;
        boot) run_boot || status=$? ;;
        switch) run_switch || status=$? ;;
        clean) run_clean || status=$? ;;
        -h|--help|help) usage ;;
        *)
          usage >&2
          status=2
          ;;
      esac

      if (( status != 0 )); then
        printf '\n%sOperation did not complete (exit %d).%s\n' "$red" "$status" "$reset" >&2
      fi
      pause_if_window
      exit "$status"
    '';
  };
in
{
  options.osUpdate = {
    host = lib.mkOption {
      type = lib.types.str;
      default = "zephyrus";
      description = "Flake nixosConfigurations output targeted by os-update.";
    };
    terminal = lib.mkOption {
      type = lib.types.enum [ "kitty" "ghostty" ];
      default = "kitty";
      description = "Terminal used when opening os-update in a window.";
    };
  };

  config = {
    programs.nh = {
      enable = true;
      flake = flakeDir;
    };

    home.packages = [ osUpdate ];

    xdg.desktopEntries.os-update = {
      name = "OS Updates";
      comment = "Update, review, and apply NixOS generations";
      exec = "${osUpdate}/bin/os-update --window";
      icon = "system-software-update";
      terminal = false;
      categories = [
        "System"
        "Settings"
      ];
    };
  };
}
