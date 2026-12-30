{ inputs, pkgs, ... }:
{
  imports = [
    ./latexTemplate.nix
    ./llm.nix
  ]; 
  
  nixpkgs.overlays = [
    inputs.espidf.overlays.default
  ];
  environment.systemPackages = [
    pkgs.gnumake
    pkgs.man-pages
    pkgs.man-pages-posix

    # C
    pkgs.clang-tools
    pkgs.gcc
    pkgs.cmake
    pkgs.valgrind

    # latex
    pkgs.texliveFull
    pkgs.texlab

    # compilation
    pkgs.flex
    pkgs.bison
    

    # java 
    pkgs.openjdk
    pkgs.plantuml
    pkgs.graphviz
    pkgs.inkscape


    pkgs.postgresql

    pkgs.esp-idf
  ];

  users.users.raph.extraGroups = [ "dialout" ]; #for flashing to esp32 
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
      libgcc
      glibc
    ];
  };
}
