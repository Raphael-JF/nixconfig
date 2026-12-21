Tout se fait avec `sudo` sur le serveur, en trois contrôles.

## 1. Chaque service est bien dans le namespace `torrent`

```bash
for u in qbittorrent sonarr radarr prowlarr seerr flaresolverr jellyfin; do
  pid=$(systemctl show -p MainPID --value "$u")
  echo "$u -> $(sudo ip netns identify "$pid")"
done
```

Chaque ligne doit afficher `torrent`. Si un service affiche une ligne vide, il est sur le réseau de l'hôte, donc hors VPN. Si le `pid` vaut 0, le nom de l'unité est différent. Repère-le avec `systemctl list-units | grep -Ei 'seerr|sonarr|radarr|prowlarr'`. Je n'ai pas vérifié les noms exacts des unités, par exemple celui de Seerr.

Pour voir la liste complète d'un coup : `sudo ip netns pids torrent`.

## 2. Leur sortie passe par AirVPN

```bash
curl -s ifconfig.me                                  # ton IP publique normale
sudo ip netns exec torrent curl -s ifconfig.me       # doit donner l'IP AirVPN
```

Les deux adresses doivent être différentes. Tu peux aussi regarder `sudo ip netns exec torrent ip route` : la route par défaut ne doit passer que par l'interface WireGuard du namespace.

## 3. Le kill-switch fonctionne

Coupe le tunnel et vérifie qu'il n'y a plus de réseau du tout :

```bash
sudo systemctl stop torrent-tunnel.service
sudo ip netns exec torrent curl -s --max-time 5 ifconfig.me   # doit échouer ou expirer
sudo systemctl start torrent-tunnel.service
```

Le nom `torrent-tunnel.service` vient de la doc de VPN-Confinement (`<nom>-tunnel.service`). Je ne l'ai pas testé sur ton système, donc vérifie-le avec `systemctl list-units | grep tunnel`.

## Bonus : l'accès depuis l'hôte

```bash
curl -sI http://192.168.15.1:8989 | head -1    # Sonarr, via nginx/authentik ça passe par là
```

Si le test 1 est propre et que le test 2 donne une IP AirVPN, tu es bon. Si un service apparaît hors namespace, c'est qu'il manque un `vpn.enable = true` (ou qu'il a un `vpn.namespace` différent).
