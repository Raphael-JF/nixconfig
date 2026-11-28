{ lib, config, ... }:

let
  inherit (lib) mkOption types;

  stringOption = mkOption { type = types.str; };
in
{
  options.globals = {
    server-url = stringOption;

    ports = mkOption {
      type = types.attrsOf types.port;
    };

    desktop = {
      ip = stringOption;
      mac = stringOption;
      luks-root-part = stringOption;
      wg-gaming-ip = stringOption;
    };

    server = {
      ip = stringOption;
      network-interface = stringOption;
      wg-home-ip = stringOption;
    };

    laptop = {
      wg-gaming-ip = stringOption;
      wg-home-ip = stringOption;
    };

    iphone.wg-home-ip = stringOption;

    raph-services = lib.mkOption {
      default = {};

      type = lib.types.attrsOf (lib.types.submodule {
        options = {
          checkhealth = lib.mkEnableOption "Healthchecks monitoring";
        };
      });
    };

    # raph-services = lib.mkOption {
    #   default = {};
    #   type = lib.types.attrsOf (lib.types.submodule {
    #     options = {
    #       registered = lib.mkOption {
    #         type = lib.types.bool;
    #         default = false;
    #       };
    #
    #       healthcheck = lib.mkOption {
    #         type = lib.types.nullOr lib.types.str;
    #         default = null;
    #       };
    #     };
    #   });
    # };  
  };

  config.globals = {
    server-url = "raph-server.duckdns.org";

    ports = {
      ssh = 22;
      adguard-backend = 53;
      http = 80;
      https = 443;
      recipiz-backend = 3000;
      adguard-frontend = 3003;
      healthchecks = 8000;
      homepage = 8082;
      homepage-auth = 8083;
      wg-server-home = 51820;
      wg-desktop-gaming = 51821;
    };

    desktop = {
      ip = "192.168.1.104";
      mac = "18:c0:4d:a3:ec:41";
      luks-root-part = "/dev/disk/by-uuid/44744f5c-5d80-4334-adfb-320cd4ecbda6";
      wg-gaming-ip = "10.101.0.1";
    };

    server = {
      ip = "192.168.1.37";
      network-interface = "enp0s20f0u4";
      wg-home-ip = "10.100.0.1";
    };

    laptop = {
      wg-gaming-ip = "10.101.0.2";
      wg-home-ip = "10.100.0.2";
    };

    iphone.wg-home-ip = "10.100.0.3";
  };

  config.assertions = lib.mapAttrsToList (name: service: {
    assertion = service.registered;
    message = "Raph's service '${name}' is not registered but you are trying to assign a healthcheck to it. Please register the service first.";
  }) config.globals.raph-services;
}
