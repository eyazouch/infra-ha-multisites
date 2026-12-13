# Infra IT – Site A: highly available multi-site web infrastructure

Team project (3 people): three sites (A, B and C) host the same student management web
application. This repository contains **site A**.

The goal is **high availability**: if a machine, a service or a whole site goes down, the
application keeps answering.

## Architecture

```
User ──HTTPS 8443──► OPNsense (firewall, NAT, DNS, IPsec)
                         │ NAT 8443 → VIP:443
                         ▼
             VIP 10.5.5.100 ── 2 × HAProxy + Keepalived (VRRP)
                         │ 443 / 80
                         ▼
             k3s cluster (2 nodes): Traefik → 2 application pods
                         │ 3306 (through the VIP)
                         ▼
             MariaDB + Galera ◄──── replication ────► sites B and C
                                  (IPsec tunnels)
```

| Machine | Address | Role |
|---|---|---|
| OPNsense | WAN 192.168.1.101 · LAN 10.5.5.1 | Firewall, NAT, DNS (Unbound), IPsec tunnels |
| haproxy1 / haproxy2 | 10.5.5.5 / 10.5.5.6 | HAProxy + Keepalived, VIP 10.5.5.100 |
| k3s-master / k3s-worker | 10.5.5.10 / 10.5.5.11 | k3s Kubernetes cluster, Traefik, application, monitoring |
| web | 10.5.5.7 | Fallback web server (Nginx + PHP) |
| mysql | 10.5.5.8 | MariaDB + Galera, backups |
| ansible | 10.5.5.20 | Ansible control node |

Site networks: A `10.5.5.0/24`, B `10.15.15.0/24`, C `10.30.30.0/24`.

### High availability

- **HAProxy**: two instances share the VIP through Keepalived (VRRP). If the first one
  fails, the second one takes over the address.
- **k3s**: two nodes, one application pod on each. A lost pod is recreated automatically.
- **Web fallback**: site A k3s → fallback web server → site B → site C.
- **Database fallback**: site A → site C → site B.
- **Galera**: the database is replicated synchronously across the three sites
  (quorum: 2 nodes out of 3).

### Main ports

| Port | Usage |
|---|---|
| 8443 / 80 | Website (HTTP redirected to HTTPS) |
| 53 | DNS |
| UDP 500 / 4500, ESP | IPsec tunnels between sites |
| 443 / 80 | HAProxy → Traefik |
| 3306 | MariaDB |
| 4567 / 4568 / 4444 | Galera (replication, IST, SST) |
| 9100 / 8405 | Metrics (node-exporter, HAProxy) |
| 6443 | Kubernetes API |

## Repository content

```
Vagrantfile                   Creates the VMs (Debian 12, VirtualBox)
ansible/
  ansible.cfg
  inventory/hosts.ini         Machines and groups
  group_vars/all.yml.example  Variables (copy to all.yml)
  playbook.yml                Order in which the roles are applied
  roles/                      The 11 roles (see below)
  *.sh                        Check and failover test scripts
```

### Ansible roles

| Role | Purpose |
|---|---|
| `network` | Default route of the VMs through OPNsense |
| `mysql` | MariaDB, application database and table |
| `web` | PHP application on Nginx (fallback server) |
| `haproxy` | HAProxy + Keepalived, VIP and fallback order |
| `k3s` | Two-node k3s cluster, Traefik on each node |
| `k3s_app` | Application image (Podman), Deployment, Service, Ingress |
| `tls` | Project certificate authority and HTTPS certificate |
| `node_exporter` | Metrics of each VM |
| `monitoring` | Prometheus and Grafana, dashboards |
| `galera` | MariaDB replication across the three sites |
| `backup` | Hourly backup, RPO metrics, restore, backup copy |

## Installation

Requirements: VirtualBox, Vagrant, and a separately configured OPNsense VM (NAT, DNS, IPsec).

1. Create the lab SSH key in `keys/`:
   ```bash
   ssh-keygen -t ed25519 -f keys/id_lab -N ""
   ```
2. Copy the variables file and replace the `A_CHANGER` values:
   ```bash
   cp ansible/group_vars/all.yml.example ansible/group_vars/all.yml
   ```
3. Create the VMs:
   ```bash
   vagrant up
   ```
4. Copy the `ansible/` folder into the ansible VM, then run the playbook:
   ```bash
   vagrant ssh ansible
   cd ~/ansible && ansible-playbook playbook.yml
   ```
   A single role can be re-run with its tag, for example `--tags monitoring`.

The application is then available at `https://app.infra.lan:8443`, and Grafana at
`https://app.infra.lan:8443/grafana`.

## Backups

- Hourly database backup (systemd timer), verified with a sha256 checksum.
- **RPO**: 1 hour. The age of the last backup is shown in Grafana.
- **Measured RTO**: about 2 s for the restore, 6 s including the checks.

## Files not published

The following files are not in the repository (see `.gitignore`): passwords (`all.yml`),
SSH keys (`keys/`), keys and certificates (`ansible/pki/`), database backups and the
OPNsense configuration.
