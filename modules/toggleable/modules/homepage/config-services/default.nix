{ config, ...}:
{
  imports = [ 
    ./infrastructure.nix
    ./media.nix
    ./saves.nix
    ./torrenting.nix
  ];

}
