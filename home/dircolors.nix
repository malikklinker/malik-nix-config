{ pkgs, ... }:

let
  dircolorsDb = pkgs.runCommand "dir_colors" { } ''
    ${pkgs.coreutils}/bin/dircolors -p \
      | ${pkgs.gnugrep}/bin/grep -Ev '^(FIFO|BLK|CHR|ORPHAN|SETUID|SETGID|CAPABILITY|STICKY_OTHER_WRITABLE|OTHER_WRITABLE|STICKY)[[:space:]]' \
      > "$out"
    cat >> "$out" <<'EOF'

    # Readable, background-free overrides for dark OLED and analogous palettes.
    # GNU defaults like OTHER_WRITABLE (34;42) and STICKY (37;44) collapse to
    # near-1:1 contrast when ANSI blue, green, and white share similar lightness.
    FIFO 33
    BLK 01;33
    CHR 01;33
    ORPHAN 01;31
    SETUID 01;04;31
    SETGID 01;04;33
    CAPABILITY 00
    STICKY_OTHER_WRITABLE 01;04;32
    OTHER_WRITABLE 01;04;34
    STICKY 01;04;36
    EOF
  '';

  lsColorsFish = pkgs.runCommand "ls-colors.fish" { } ''
    value="$(TERM=xterm-256color ${pkgs.coreutils}/bin/dircolors -b ${dircolorsDb} \
      | ${pkgs.gnused}/bin/sed -n "s/^LS_COLORS='\(.*\)';$/\1/p")"
    if [ -z "$value" ]; then
      echo "Failed to generate LS_COLORS from ${dircolorsDb}" >&2
      exit 1
    fi
    printf "set -gx LS_COLORS '%s'\n" "$value" > "$out"
  '';
in
{
  xdg.configFile."dir_colors".source = dircolorsDb;
  xdg.configFile."fish/conf.d/10-ls-colors.fish".source = lsColorsFish;
}
