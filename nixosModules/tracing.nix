{ pkgs, lib, ... }:
{
  programs.bcc.enable = true;
  programs.sysdig.enable = false; # when testing

  environment.systemPackages = [
    pkgs.strace

    # we want to use trace from bcc
    (lib.lowPrio pkgs.perf)
  ];
}
