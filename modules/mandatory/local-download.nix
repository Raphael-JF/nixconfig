{ pkgs, ... }:

let
  dl-client = pkgs.writeShellApplication {
    name = "dl-client";
    runtimeInputs = with pkgs; [ coreutils gnutar pv netcat-openbsd ];
    text = ''
      if [ $# -ne 2 ]; then
        echo "usage: dl-client <dossier> <hôte>" >&2
        exit 1
      fi

      src=$(realpath -e "$1")
      host=$2
      port=''${DL_PORT:-9000}
      size=$(du -sb "$src" | cut -f1)

      tar -C "$(dirname "$src")" -cf - "$(basename "$src")" \
        | pv -s "$size" \
        | nc -N "$host" "$port"
    '';
  };

  dl-server = pkgs.writeShellApplication {
    name = "dl-server";
    runtimeInputs = with pkgs; [ coreutils gnutar pv netcat-openbsd ];
    text = ''
      if [ $# -ne 1 ]; then
        echo "usage: dl-server <destination>" >&2
        exit 1
      fi

      dest=$1
      port=''${DL_PORT:-9000}
      rule=(nixos-fw -p tcp --dport "$port" -j nixos-fw-accept)

      mkdir -p "$dest"

      sudo ${pkgs.iptables}/bin/iptables -I "''${rule[@]}"
      trap 'sudo ${pkgs.iptables}/bin/iptables -D "''${rule[@]}"' EXIT

      echo "En écoute sur le port $port..."
      nc -l "$port" | pv | tar -C "$dest" -xf -
    '';
  };
in
{
  environment.systemPackages = [ dl-client dl-server ];
}
