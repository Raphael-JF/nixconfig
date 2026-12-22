{ lib, config, ... }:

let
  wg = import ./functions.nix { inherit config lib; };

  laptop = config.globals.laptop;
  desktop = config.globals.desktop;

  gamingPort = config.globals.ports.wg-desktop-gaming;
  homePort = config.globals.ports.wg-server-home;


in
lib.mkMerge [
  (wg.mkNetworkManager {
    interface = "wg-gaming";
    privateKeySecret = "laptop-wg-gaming";

    peers = [
      {
        publicKey = wg.pub ./keys/desktop-gaming.pub;
        endpoint = "${config.globals.server-url}:${toString gamingPort}";
        allowedIPs = [ "${desktop.wg-gaming-ip}/32" ];
        persistentKeepalive = 25;
      }
      {
        publicKey = wg.pub ./keys/desktop-gaming-windows.pub;
        endpoint = "${config.globals.server-url}:${toString gamingPort}";
        allowedIPs = [ "${desktop.wg-gaming-windows-ip}/32" ];
        persistentKeepalive = 25;
      }
    ];

    ipv4 = {
      method = "manual";
      address1 = "${laptop.wg-gaming-ip}/24";
      "never-default" = true;
    };

    # IPv6 is supported by the helper. Keep the existing profile behavior
    # until IPv6 tunnel addresses and peer AllowedIPs have been allocated.
    ipv6.method = "disabled";
  })

  (wg.mkNetworkManager {
    interface = "wg-home";
    privateKeySecret = "laptop-wg-home";

    peers = [
      {
        publicKey = wg.pub ./keys/server-home.pub;
        endpoint = "${config.globals.server-url}:${toString homePort}";
        allowedIPs = [ "0.0.0.0/0" "::/0"]; # route all traffic through the server
        persistentKeepalive = 25;
      }
    ];

    ipv4 = {
      method = "manual";
      address1 = "${laptop.wg-home-ip}/24";
      "never-default" = false;
      dns = "${config.globals.server.wg-home-ip}";
      dns-priority = -50;
      dns-search = "~.;";
    };

    # IPv6 is supported by the helper. Keep the existing profile behavior
    # until IPv6 tunnel addresses and peer AllowedIPs have been allocated.
    ipv6 = {
      method = "manual";
      address1 = "fd00:100::4/64";
      never-default = false;
    };
  })

  {
    sops.secrets = {
      "laptop-wg-gaming" = {
        sopsFile = ./keys/laptop-gaming.key;
        format = "binary";
      };

      "laptop-wg-home" = {
        sopsFile = ./keys/laptop-home.key;
        format = "binary";
      };
    };

    ## to see if the firewall is dropping packets from wg-home to the server's network interface, enable this logging option
    # see with ' journalctl -k | grep "rpfilter drop" '
    # networking.firewall.logReversePathDrops = true;
  }
]
