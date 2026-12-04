{ inputs, config, ... }:

let
  ports = config.globals.ports;
  domain = "recipiz.${config.globals.server-url}";
in
{
  imports = [
    inputs.recipiz.nixosModules.default
  ];

  services.recipiz = {
    enable = true;

    backendPort = ports.recipiz-backend;
    frontendPort = ports.recipiz-frontend;
    frontendUrl = domain;

    auth = {
      loginUrl = "/_auth/login";
      logoutUrl = "/_auth/logout";
      meUrl = "/_auth/me";
    };
  };
}
