{lib, ...}:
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
      wg-gaming-windows-ip = stringOption;
      wg-home-ip = stringOption;

    };

    server = {
      ip = stringOption;
      network-interface = stringOption;
      wg-home-ip = stringOption;
      wg-guest-ip = stringOption;
    };

    laptop = {
      wg-gaming-ip = stringOption;
      wg-home-ip = stringOption;
    };

    iphone = {
      wg-home-ip = stringOption;
      wg-gaming-ip = stringOption;
    };
  };
}
