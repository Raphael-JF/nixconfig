Pour éviter de compiler sur desktop (peu d'espace disque)
### **1. Sur le serveur : build**

```bash
cd ~/nixconfig

nix build .#nixosConfigurations.desktop.config.system.build.toplevel
```

Le résultat sera disponible via :

```bash
readlink result
```

### **2. Transférer vers le desktop**

Depuis le serveur :

```bash
nix copy --to ssh-ng://raph@192.168.1.104 ./result
```

### **3. Sur le desktop : activer**

```bash
sudo nix build --profile /nix/var/nix/profiles/system \
  /nix/store/xxxxx-nixos-system-raph-desktop-...
```

Puis :

```bash
sudo /nix/store/xxxxx-nixos-system-raph-desktop-.../bin/switch-to-configuration switch
```

Petite précision : `nix copy` transfère toute la closure, pas seulement le résultat principal. Et le build se fait entièrement sur le serveur.


### taille de la closure
Pour voir la taille de la closure. Sur le serveur, après ton build :

```bash
nix path-info -Sh ./result
```
