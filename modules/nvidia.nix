{ config, lib, pkgs, ... }:

{
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;
    open = true;
    nvidiaSettings = true;

    # PRIME render offload keeps the AMD iGPU doing everyday desktop work and
    # lets selected apps use the RTX 4070. On this Zephyrus, lspci reports the
    # NVIDIA GPU at 0000:64:00.0 (PCI bus 64 is decimal 100).
    prime = {
      amdgpuBusId = "PCI:101@0:0:0";
      nvidiaBusId = "PCI:100@0:0:0";
      offload.enable = true;
      offload.enableOffloadCmd = true;
    };
  };

  # nixpkgs adds nvidia_uvm to boot.kernelModules when open = true (for CUDA),
  # which makes systemd-modules-load synchronously initialize the NVIDIA stack
  # on the boot critical chain (~1.7s). Keep all other kernelModules in
  # modules-load.d and load nvidia_uvm asynchronously once the greeter starts.
  environment.etc."modules-load.d/nixos.conf".source = lib.mkForce (
    pkgs.writeText "nixos.conf" (
      lib.concatStringsSep "\n" (lib.remove "nvidia_uvm" config.boot.kernelModules) + "\n"
    )
  );

  systemd.services.nvidia-uvm-load = {
    description = "Load nvidia_uvm kernel module asynchronously after boot";
    wantedBy = [ "graphical.target" ];
    after = [ "display-manager.service" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.kmod}/bin/modprobe nvidia_uvm";
    };
  };
}
