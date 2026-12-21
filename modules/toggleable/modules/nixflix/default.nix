# flake.nix : inputs.nixflix = { url = "github:kiriwalawren/nixflix"; inputs.nixpkgs.follows = "nixpkgs"; };
# + inputs.nixflix.nixosModules.default dans les modules de mkHost (ou imports du module qbittorent)

{ lib, config, ... }:
  
{
  imports = [
    ./raph-services.nix
  ];

  sops.secrets.airvpn-conf = { sopsFile = ../../../../secrets/airvpn.conf.enc; format = "binary"; };

  nixflix = {
    enable = true;
    mediaDir = "/torrents/media";           # même FS que les téléchargements (hardlinks)
    nginx.enable = false;                   # tu as déjà ton nginx + authentik

    vpn = {
      enable = true;
      namespace = "torrent";
      wgConfFile = config.sops.secrets.airvpn-conf.path;
      allowedIngress = [ ];                 # par défaut 192.168.1.0/24 : à fermer
      allowedTCPPorts = [ config.globals.ports.qbittorrent-torrenting ];
      allowedUDPPorts = [ config.globals.ports.qbittorrent-torrenting ];
    };

    torrentClients.qbittorrent.enable = true;   # confiné par défaut avec vpn.enable
    prowlarr.enable = true;
    sonarr.enable   = true;
    radarr.enable   = true;
    seerr.enable    = true;
    jellyfin = { enable = true; vpn.enable = true; };  # false par défaut, donc à activer
  };
}
