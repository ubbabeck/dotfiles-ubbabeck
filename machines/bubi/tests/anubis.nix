# Exercises the real Anubis instance and policy from ../modules/anubis.nix with
# the user agents Nextcloud's clients send. Only the site behind Anubis is a
# stand-in, because what matters here is which requests get through to it.
let
  backend = import ../modules/anubis-backend.nix;
  host = "cloud.ubbabeck.com";
in
{
  name = "bubi-anubis";

  nodes = {
    client = { };

    server =
      { config, ... }:
      {
        imports = [ ../modules/anubis.nix ];

        networking.firewall.allowedTCPPorts = [ 80 ];

        services.nginx = {
          enable = true;
          recommendedProxySettings = true;
          virtualHosts = {
            public = {
              serverName = host;
              listen = [
                {
                  addr = "0.0.0.0";
                  port = 80;
                }
              ];
              locations."/".proxyPass = "http://unix:${config.services.anubis.instances.default.settings.BIND}";
            };
            backend = {
              serverName = host;
              listen = [ backend ];
              # X-Real-IP is what Nextcloud reads the client address from.
              locations."/".return = ''200 "backend reached from $http_x_real_ip\n"'';
            };
          };
        };
      };
  };

  testScript =
    { nodes, ... }:
    ''
      import shlex

      HOST = "${host}"
      CLIENT_IP = "${nodes.client.networking.primaryIPAddress}"

      FIREFOX = "Mozilla/5.0 (X11; Linux x86_64; rv:140.0) Gecko/20100101 Firefox/140.0"
      THUNDERBIRD = "Mozilla/5.0 (X11; Linux x86_64; rv:140.0) Gecko/20100101 Thunderbird/140.0"
      DESKTOP = "Mozilla/5.0 (Linux) mirall/3.17.2 (Nextcloud, nixos-6.18 ClientArchitecture: x86_64 OsArchitecture: x86_64)"
      ANDROID = "Mozilla/5.0 (Android) Nextcloud-android/3.33.0"
      IOS = "Mozilla/5.0 (iOS) Nextcloud-iOS/7.0.0"
      GPTBOT = "Mozilla/5.0 AppleWebKit/537.36 (KHTML, like Gecko; compatible; GPTBot/1.1; +https://openai.com/gptbot)"


      def fetch(user_agent, path, method="GET", headers=()):
          args = ["curl", "-sS", "-X", method, "-H", f"Host: {HOST}", "-A", user_agent]
          for header in headers:
              args += ["-H", header]
          args.append(f"http://server{path}")
          return client.succeed(shlex.join(args))


      def describe(user_agent, path, method, body):
          return f"{method} {path} as {user_agent!r} returned: {body[:300]!r}"


      def assert_passes(user_agent, path, method="GET"):
          body = fetch(user_agent, path, method)
          assert "backend reached" in body, describe(user_agent, path, method, body)


      def assert_challenged(user_agent, path, method="GET"):
          body = fetch(user_agent, path, method)
          assert "not a bot!" in body, describe(user_agent, path, method, body)


      def assert_denied(user_agent, path, method="GET"):
          body = fetch(user_agent, path, method)
          assert "Access Denied" in body, describe(user_agent, path, method, body)


      start_all()
      server.wait_for_unit("anubis-default.service")
      # The unit counts as started before Anubis has created its socket.
      server.wait_for_file("${nodes.server.services.anubis.instances.default.settings.BIND}")
      server.wait_for_unit("nginx.service")
      server.wait_for_open_port(80)
      client.wait_for_unit("multi-user.target")

      with subtest("browsers must solve a challenge"):
          assert_challenged(FIREFOX, "/")
          assert_challenged(FIREFOX, "/index.php/login")
          assert_challenged(FIREFOX, "/s/public-share-token")

      with subtest("sync clients reach Nextcloud's API without a challenge"):
          assert_passes(DESKTOP, "/status.php")
          assert_passes(DESKTOP, "/remote.php/dav/files/alice/", "PROPFIND")
          assert_passes(DESKTOP, "/remote.php/dav/files/alice/Photos%20Backup/a.jpg", "PUT")
          assert_passes(ANDROID, "/ocs/v2.php/cloud/capabilities?format=json")
          assert_passes(IOS, "/ocs/v1.php/cloud/user?format=json")
          assert_passes(FIREFOX, "/public.php/dav/files/token/", "PROPFIND")

      with subtest("clients can log in and show avatars and previews"):
          assert_passes(DESKTOP, "/index.php/login/v2", "POST")
          # Nextcloud runs with front_controller_active, so the poll URL it
          # hands to clients has no /index.php.
          assert_passes(DESKTOP, "/login/v2/poll", "POST")
          assert_passes(ANDROID, "/index.php/avatar/alice/64")
          assert_passes(IOS, "/index.php/core/preview?fileId=1&x=128&y=128&a=true")
          assert_passes(DESKTOP, "/index.php/core/preview.png?file=/a.jpg")

      with subtest("CalDAV and CardDAV work"):
          assert_passes(THUNDERBIRD, "/.well-known/caldav")
          assert_passes(THUNDERBIRD, "/.well-known/carddav")
          assert_passes(THUNDERBIRD, "/remote.php/dav/calendars/alice/personal/", "REPORT")

      with subtest("exemptions do not extend to other paths"):
          assert_challenged(DESKTOP, "/apps/files/")
          assert_challenged(FIREFOX, "/remote.phpx")
          assert_challenged(FIREFOX, "/ocsfoo")
          assert_challenged(FIREFOX, "/index.php/login/v22")

      with subtest("AI scrapers stay blocked even on exempted paths"):
          assert_denied(GPTBOT, "/")
          assert_denied(GPTBOT, "/remote.php/dav/files/alice/")

      with subtest("the backend sees the real client address"):
          assert f"from {CLIENT_IP}" in fetch(DESKTOP, "/status.php")

      with subtest("clients cannot spoof their address"):
          body = fetch(DESKTOP, "/status.php", headers=["X-Real-IP: 203.0.113.9"])
          assert f"from {CLIENT_IP}" in body, body
    '';
}
