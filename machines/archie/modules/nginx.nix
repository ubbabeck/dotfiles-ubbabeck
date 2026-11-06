{ self, ... }:
let
  inherit (self.lib) ztIp;
  bubi = "[${ztIp "bubi"}]";
in
{
  # TLS passthrough: bubi holds the certificate so archie never sees
  # plaintext. PROXY protocol carries the client address across the hop.
  services.nginx.streamConfig = ''
    server {
      listen 0.0.0.0:443;
      listen [::]:443;
      proxy_pass ${bubi}:443;
      proxy_protocol on;
    }

    # No proxy_protocol here: WireGuard would reject the extra header.
    # The timeout only has to outlast the client's 25s keepalive; keeping it
    # short limits how many worker connections spoofed UDP can tie up.
    server {
      listen 0.0.0.0:51820 udp reuseport;
      proxy_pass ${bubi}:51820;
      proxy_timeout 60s;
    }
  '';

  # WireGuard relay for the bubi exit node: bubi's site cannot accept inbound
  # traffic. Packets stay end-to-end encrypted, archie only sees ciphertext.
  networking.firewall.allowedUDPPorts = [ 51820 ];

  # Plain HTTP is forwarded so bubi can answer ACME http-01 challenges and
  # issue its own https redirect.
  services.nginx.virtualHosts."ubbabeck.com" = {
    serverAliases = [ "www.ubbabeck.com" ];
    locations."/".proxyPass = "http://${bubi}:80";
  };
  services.nginx.virtualHosts."cloud.ubbabeck.com".locations."/".proxyPass = "http://${bubi}:80";
}
