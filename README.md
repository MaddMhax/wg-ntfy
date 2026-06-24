# wg-ntfy
 
Notifications [NTFY](https://ntfy.sh) lors des connexions et déconnexions de peers sur un serveur WireGuard conteneurisé.
 
Le service surveille en continu l'état des handshakes WireGuard et envoie une notification NTFY quand un peer se connecte (avec son IP source) ou se déconnecte. Tourne lui-même dans un conteneur, sans accès au socket Docker.
 
## Fonctionnement
 
WireGuard étant un protocole sans état, il n'existe pas d'événement « connexion/déconnexion ». Le service déduit donc l'état des peers en surveillant l'ancienneté de leur dernier handshake : un peer dont le handshake date de moins de `THRESHOLD` secondes est considéré actif, au-delà il est considéré déconnecté. Les notifications ne sont envoyées qu'aux transitions (actif → inactif et inversement), pas à chaque scrutation.
 
Conséquence : les déconnexions sont détectées avec un délai d'environ `THRESHOLD` secondes, pas instantanément.
 
## Architecture
 
Le conteneur partage la stack réseau du conteneur WireGuard (`network_mode: container:...`) et dispose de la capability `NET_ADMIN`, ce qui lui permet de lire l'interface `wg0` directement avec `wg show`, sans monter `/var/run/docker.sock`.
 
## Fichiers
 
| Fichier | Rôle |
|---|---|
| `wg-notify.sh` | Script de surveillance et d'envoi des notifications |
| `Dockerfile` | Image Alpine + bash, curl, wireguard-tools |
| `docker-compose.yml` | Déploiement du service |
| `.env` | Configuration (à créer, non versionné) |
 
## Configuration
 
Crée un fichier `.env` à côté du `docker-compose.yml` :
 
```bash
WG_INTERFACE=wg0
NTFY_URL=https://ntfy.tondomaine.fr/updates
NTFY_USER=toto
NTFY_PASS=tonmotdepasse
THRESHOLD=180
POLL_INTERVAL=30
VPS_NAME=mon-vps
```
 
| Variable | Défaut | Description |
|---|---|---|
| `WG_INTERFACE` | `wg0` | Nom de l'interface WireGuard |
| `NTFY_URL` | *(requis)* | URL complète du topic NTFY |
| `NTFY_USER` / `NTFY_PASS` | *(vide)* | Identifiants si le topic est protégé |
| `THRESHOLD` | `180` | Délai (s) au-delà duquel un peer est considéré déconnecté |
| `POLL_INTERVAL` | `30` | Fréquence (s) de scrutation |
| `VPS_NAME` | `$(hostname)` | Nom affiché dans la notif — **à renseigner** (dans un conteneur, `hostname` renvoie l'ID du conteneur) |
 
Protège le fichier et exclus-le du dépôt :
 
```bash
chmod 600 .env
echo ".env" >> .gitignore
```
 
## Démarrage
 
Le conteneur WireGuard (ici nommé `wireguard-vpn`) doit déjà tourner — adapte le `network_mode` dans le `docker-compose.yml` à son nom.
 
```bash
docker compose up -d --build
```
 
Vérifie que la lecture de l'interface fonctionne :
 
```bash
docker exec wg-notify wg show wg0 dump
```
 
Si la liste des peers s'affiche, le service est opérationnel. Une sortie vide ou une erreur de permission peut indiquer une image WireGuard en mode userspace (`wireguard-go`), incompatible avec cette approche sans socket.
 
## Notes
 
- Le `curl` vers NTFY sort par le réseau du conteneur WireGuard ; en cas de routage « full tunnel », vérifie que le domaine NTFY reste joignable.
- Ne pas descendre `THRESHOLD` sous ~150 s : le handshake se renouvelle environ toutes les 2 minutes, un seuil trop bas génère de faux positifs de déconnexion.
