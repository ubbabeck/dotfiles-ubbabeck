{ config, ... }:
let
  backend = import ./anubis-backend.nix;
in
{
  # Runs on bubi because archie only passes TLS through and never sees HTTP.
  # One instance serves every site: Anubis keeps the Host header, so nginx
  # still picks the right backend vhost.
  services.anubis.instances.default = {
    settings = {
      TARGET = "http://${backend.addr}:${toString backend.port}";
      # Otherwise the post-challenge redirect is an open redirect.
      REDIRECT_DOMAINS = "ubbabeck.com,www.ubbabeck.com";
    };
  };

  # The socket is only accessible to Anubis's group.
  users.users.${config.services.nginx.user}.extraGroups = [ config.users.groups.anubis.name ];
}
