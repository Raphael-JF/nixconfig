{config, ...}:
{
  imports = [
    ./options.nix
  ];
  config.globals = {
    server-url = "raph-server.duckdns.org";

    ports = {
      ssh = 22;
      adguard-backend = 53;
      http = 80;
      https = 443;
      recipiz-backend = 3000;
      recipiz-frontend = 3001;
      adguard-frontend = 3003;

      bazarr = 6767;
      
      healthchecks = 8000;
      qbittorrent-frontend = 8010;
      homepage = 8082;
      jellyfin = 8096;

      authentix-server-http = 9000;
      authentix-worker-http = 9001;

      authelia = 9091;
      jackett = 9117;

      authentix-server-metrics = 9300;
      authentix-worker-metrics = 9301;

      qbittorrent-torrenting = 46777; # must be the same as the port in airvpn
      wg-server-home = 51820;
      wg-desktop-gaming = 51821;
      wg-server-guest = 51822;
    };

    desktop = {
      ip = "192.168.1.104";
      mac = "18:c0:4d:a3:ec:41";
      luks-root-part = "/dev/disk/by-uuid/44744f5c-5d80-4334-adfb-320cd4ecbda6";
      wg-gaming-ip = "10.101.0.1";
      wg-gaming-windows-ip = "10.101.0.254";
      wg-home-ip = "10.100.0.4";
    };

    server = {
      ip = "192.168.1.37";
      network-interface = "lan0";
      wg-home-ip = "10.100.0.1";
      wg-guest-ip = "10.102.0.1";
    };

    laptop = {
      wg-gaming-ip = "10.101.0.2";
      wg-home-ip = "10.100.0.2";
    };

    iphone = {
      wg-home-ip = "10.100.0.3";
      wg-gaming-ip = "10.101.0.3";
    };
  };
}
