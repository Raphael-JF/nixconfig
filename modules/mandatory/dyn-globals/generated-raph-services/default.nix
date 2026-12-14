{ lib, config, ... }:

let
  services = config.globals.raph-services;

  filters = {
    aliased-raph-services = s: s.aliases.enable;
    checked-raph-services = s: s.aliases.enableHealthcheck;
    proxy-protected-raph-services = s: s.auth.method != null && s.auth.method == "proxy";
  };
in
{
  options.globals.generated = lib.mapAttrs
    (name: _: lib.mkOption {
      type = lib.types.attrsOf lib.types.attrs;
      readOnly = true;
      description = "Automatically generated ${name}";
    })
    filters;

  config.globals.generated = lib.mapAttrs
    (_: predicate:
      lib.filterAttrs (_: service: predicate service) services)
    filters;
}
