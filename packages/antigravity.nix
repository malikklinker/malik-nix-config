{ pkgs, inputs }:
let
  current = import inputs.nixpkgs-antigravity {
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = pkgs.config.allowUnfree or false;
  };
  # Official upstream releases ahead of nixpkgs, pinned for this laptop.
  appVersion = "2.36.0";
  cliVersion = "1.5.21";
in
assert pkgs.stdenv.hostPlatform.system == "x86_64-linux";
{
  antigravity-ide = current.antigravity-ide;
  antigravity-hub = current.antigravity-hub.overrideAttrs (old: {
    version = appVersion;
    src = current.fetchurl {
      url = "https://storage.googleapis.com/antigravity-public/antigravity-hub/${appVersion}-5596661662220288/linux-x64/Antigravity.tar.gz";
      hash = "sha256-b+QY8I52DAt/KXXfna7262y8R8ZRYSUTSeDOJVxgj7Y=";
    };
    passthru = old.passthru // { buildId = "5596661662220288"; };
  });
  antigravity-cli = current.antigravity-cli.overrideAttrs (old: {
    version = cliVersion;
    src = current.fetchurl {
      url = "https://storage.googleapis.com/antigravity-public/antigravity-cli/${cliVersion}-5042421164277760/linux-x64/cli_linux_x64.tar.gz";
      hash = "sha512-pR6DiOoreRy+My+H9P7m1y0jr0Vo+Rg/0blBC+i0KLed4uQWSMb09Q485dCQFhYJURreR8lGfDc6uEUp3jvc7w==";
    };
    passthru = old.passthru // { wholeVersion = "${cliVersion}-5042421164277760"; };
  });
}
