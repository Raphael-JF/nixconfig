{ ... }:
{
  imports = [
    ./adguard
    ./bash.nix
    ./boot.nix  
    ./dyn-globals
    ./locale.nix
    ./local-download.nix
    ./nix.nix
    ./networking.nix
    ./packages.nix
    ./raph-user.nix
    ./security.nix
    ./ssh-client.nix
    ./ssh-server.nix
    ./git.nix
    ./nvim.nix
    ./remote-boot
    ./wireguard
    ./backup-raid
  ];
}
