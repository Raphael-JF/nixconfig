{ inputs, config, ... }:
{
  imports = [
    inputs.recipiz.nixosModules.default
    ./postgresql.nix
  ];
  config = {
    services.recipiz = {
      enable = true;

      packageDirectory = "/var/lib/recipiz";
      backendPort = config.globals.ports.recipiz-backend;
      frontendUrl = "recipiz.${config.globals.server-url}";
    };

    globals.raph-services.recipiz.auth = {
      enable = true;
      domain = config.services.recipiz.frontendUrl;
      allowedGroups = [ "recipiz" ];
    };
  };
}
