{ pkgs, ... }:
{
  # Shared by exit node and clients so public keys land at a predictable path
  # for self.lib.wgPub.
  clan.core.vars.generators.wg-exit = {
    files.privatekey = { };
    files.publickey.secret = false;
    runtimeInputs = [ pkgs.wireguard-tools ];
    script = ''
      wg genkey > $out/privatekey
      wg pubkey < $out/privatekey > $out/publickey
    '';
  };
}
