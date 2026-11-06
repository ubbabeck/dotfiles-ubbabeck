{ lib, self }:
{
  # ZeroTier address of a clan machine in the ubbabeck network, read from
  # the public vars so it is known at eval time on every machine.
  ztIp =
    machine:
    lib.trim (
      self.inputs.clan-core.lib.getPublicValue {
        flake = self;
        generator = "zerotier-ip-${machine}-zerotier-ubbabeck";
        file = "ip";
      }
    );

  # WireGuard public key of a machine, trimmed because `wg pubkey` output ends
  # in a newline and peer publicKey options must be a single line.
  wgPub =
    machine:
    lib.trim (
      self.inputs.clan-core.lib.getPublicValue {
        flake = self;
        inherit machine;
        generator = "wg-exit";
        file = "publickey";
      }
    );
}
