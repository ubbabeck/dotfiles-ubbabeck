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
      REDIRECT_DOMAINS = "ubbabeck.com,www.ubbabeck.com,cloud.ubbabeck.com";
    };

    # Nextcloud's sync, calendar and contacts clients cannot solve challenges
    # but mostly send Mozilla-style user agents, which get challenged like
    # browsers. Appended after the default rules, so known AI scrapers are
    # still denied on these paths. .well-known is already allowed by default.
    policy.extraBots = [
      {
        name = "nextcloud-clients";
        path_regex = "^/(?:(?:remote|public|status)\\.php|ocs|ocs-provider|ocm-provider|(?:index\\.php/)?(?:login/v2|avatar|core/preview(?:\\.png)?))(?:/|$)";
        action = "ALLOW";
      }
    ];
  };

  # The socket is only accessible to Anubis's group.
  users.users.${config.services.nginx.user}.extraGroups = [ config.users.groups.anubis.name ];
}
