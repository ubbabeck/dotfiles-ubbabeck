{
  config,
  self,
  ...
}:
{
  imports = [ ../../../nixosModules/wg-exit-key.nix ];

  # Start on demand with `systemctl start wg-quick-wg0`. Do not combine with a
  # connected Mullvad session: both would claim the default route.
  networking.wg-quick.interfaces.wg0 = {
    autostart = false;
    address = [ "172.16.100.2/32" ];
    dns = [ "9.9.9.9" ];
    privateKeyFile = config.clan.core.vars.generators.wg-exit.files.privatekey.path;
    peers = [
      {
        publicKey = self.lib.wgPub "bubi";
        # archie's public address, which relays UDP on to bubi. Must not be a
        # ZeroTier address: ZeroTier's own UDP follows the default route into
        # this tunnel, so riding on it would deadlock.
        endpoint = "178.238.236.110:51820";
        # ::/0 keeps IPv6 from leaking around the tunnel; bubi has no global
        # IPv6, so such traffic is dropped rather than routed.
        allowedIPs = [
          "0.0.0.0/0"
          "::/0"
        ];
        persistentKeepalive = 25;
      }
    ];
  };
}
