{
  description = "raph's NixOS infrastructure";

  inputs = {
    stable-nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    unstable-nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";


    # this is the nixpkgs on 24 december 2026. I plan to go to a stable release of nixpkgs, but i want to avoid downgrading some important services (especially on server), so i will wait a bit before doing that. Apparently it is possible to know the packages that will be downgraded by a rebuild, so i can use that to decide if i want to go to a stable release or not.
    # DONT FORGET TO REMOVE THE NIXPKGS overlay in authentik/default.nix because i did that for a dependency for authentik
    locked-nixpkgs.url = "github:NixOS/nixpkgs/cdaea047fcab9e534ffff5011e32872ec500665d";

    server-nixpkgs.follows = "locked-nixpkgs";
    laptop-nixpkgs.follows = "locked-nixpkgs";
    desktop-nixpkgs.follows = "stable-nixpkgs";


    nixpkgs-opencode.url = "github:NixOS/nixpkgs/9fbb54b33e91ee4ca368e35a78e0613c720600b3";


    nixflix.url = "github:kiriwalawren/nixflix";
    nixflix.inputs.nixpkgs.follows = "server-nixpkgs";# because only server uses it  

    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "laptop-nixpkgs"; # because only laptop uses it

    espidf.url = "github:hnaderi/espidf-nix";
    espidf.inputs.nixpkgs.follows = "stable-nixpkgs"; 
 
    myNvim.url = "path:./packages/nvim";
    myNvim.inputs.nixpkgs.follows = "unstable-nixpkgs"; # to have the latest version

    latexTemplates.url = "github:Raphael-JF/Latex-templates"; 
    latexTemplates.inputs.nixpkgs.follows = "stable-nixpkgs";
   
    recipiz.url = "github:Raphael-JF/Recipiz";
    recipiz.inputs.nixpkgs.follows = "stable-nixpkgs";

    sopsNix.url = "github:Mic92/sops-nix";
    sopsNix.inputs.nixpkgs.follows = "stable-nixpkgs";
  };

outputs = { self, ... }@inputs:
  let
    _lib = inputs.server-nixpkgs.lib; # just for the genAttrs at the bottom

    hosts = [ "server" "laptop" "desktop" ];

    hostNixpkgs = {
      server = inputs.server-nixpkgs;
      laptop = inputs.laptop-nixpkgs;
      desktop = inputs.desktop-nixpkgs;
    };

    mkHost = hostname:
      let
        nixpkgs = hostNixpkgs.${hostname};
        lib = nixpkgs.lib;

        pkgs = import nixpkgs {
          system = "x86_64-linux";
          config.allowUnfree = true;
        };
      in
      lib.nixosSystem {
        system = "x86_64-linux";
        inherit pkgs;

        specialArgs = {
          inherit inputs hostname;

          pkgs-opencode =
            inputs.nixpkgs-opencode.legacyPackages.x86_64-linux;
        };

        modules = [
          inputs.disko.nixosModules.disko
          inputs.sopsNix.nixosModules.sops
          inputs.nixflix.nixosModules.default
          ./hosts/${hostname}
        ];
      };
  in
  {
    nixosConfigurations = _lib.genAttrs hosts mkHost;
  };
}
