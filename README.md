# OpenDaylight Vanadium — Single-Node Docker Deployment

A minimal Docker deployment for **OpenDaylight Vanadium (0.23.1)** with **RESTCONF (HTTP)** and **OpenFlow 1.3 (TCP)**.

Built for INSA Software-Defined Networking (SDN) Internship.

---

## Key Features

- **Single ODL instance** running in Docker
- **RESTCONF API** on port `8181` (HTTP) for northbound SDN management
- **OpenFlow 1.3** on port `6653` (TCP) for southbound switch connections
- **Auto-installed features**: `odl-restconf-nb`, `odl-openflowplugin-flow-services-ui`, `odl-mdsal-distributed-datastore`, `odl-jolokia`
- **Persistent data** via Docker volumes
- **Health checks** built into the Docker image

---

## Quick Start

### 1. Clone and Navigate
```bash
git clone <repository-url> odl-gravity
cd odl-gravity/odl-single
```

### 2. Build and Start
```bash
docker compose up -d --build
```

### 3. Wait for ODL to Start
ODL takes approximately **60–120 seconds** to fully initialize on first boot. Monitor startup progress:
```bash
docker compose logs -f
```
Look for the Karaf shell prompt or feature installation messages. Once you see features loading, RESTCONF will be available shortly after.

### 4. Verify RESTCONF
```bash
curl -u admin:admin http://localhost:8181/rests/data/network-topology:network-topology?content=nonconfig
```

A successful response returns a JSON document with `network-topology` data.

---

## Connecting Mininet

### Prerequisites
- **Mininet VM** running in VirtualBox with a **Host-Only adapter**
- The Host-Only adapter gives the Windows host an IP like `192.168.56.1` (verify with `ipconfig` on Windows)
- The Mininet VM gets an IP like `192.168.56.102` (verify with `ip addr` inside the VM)

### Launch Mininet with ODL as Controller

From inside the Mininet VM:

```bash
# Basic topology (1 switch, 2 hosts)
sudo mn --controller=remote,ip=192.168.56.1,port=6653 --switch ovs,protocols=OpenFlow13

# Tree topology (depth=2, fanout=2 → 3 switches, 4 hosts)
sudo mn --controller=remote,ip=192.168.56.1,port=6653 --switch ovs,protocols=OpenFlow13 --topo tree,depth=2,fanout=2
```

> **Note**: Replace `192.168.56.1` with your actual Windows host IP on the Host-Only adapter.

### Test Connectivity Inside Mininet
```bash
mininet> pingall
```

### Verify Switches Appear in ODL
After connecting Mininet, query the RESTCONF topology API from your Windows host:
```bash
curl -u admin:admin http://localhost:8181/rests/data/network-topology:network-topology?content=nonconfig
```

Connected switches should appear under `topology-id: flow:1`.

---

## Verification Commands

### RESTCONF API
```bash
# Network topology (shows connected switches)
curl -u admin:admin http://localhost:8181/rests/data/network-topology:network-topology?content=nonconfig

# Inventory (shows switch details, ports, tables)
curl -u admin:admin http://localhost:8181/rests/data/opendaylight-inventory:nodes?content=nonconfig
```

### Jolokia (JMX Monitoring)
```bash
# Shard Manager status
curl -u admin:admin http://localhost:8181/jolokia/read/org.opendaylight.controller:Category=ShardManager,name=shard-manager-config,type=DistributedConfigDatastore
```

### Karaf SSH Console
```bash
ssh -p 8101 karaf@localhost
# Password: karaf
```

Useful Karaf commands:
```
feature:list -i          # List installed features
log:tail                 # Follow ODL log
system:shutdown          # Graceful shutdown
```

### Docker Health
```bash
docker compose ps        # Check container health status
docker compose logs -f   # Follow logs
```

---

## Stopping and Cleanup

```bash
# Stop (preserves data volume)
docker compose down

# Stop and remove data volume (full reset)
docker compose down -v

# Rebuild after changes
docker compose up -d --build
```

---

## Repository Structure

```
odl-single/
├── Dockerfile                 # Downloads ODL, installs features, starts Karaf
├── docker-compose.yml         # Single ODL service definition
├── .env                       # ODL version
├── README.md                  # This file
├── .gitignore
├── .dockerignore
└── config/
    └── default-openflow-connection-config.xml   # OpenFlow TCP on port 6653
```

---

## Ports

| Port | Protocol | Purpose |
|------|----------|---------|
| 8181 | HTTP     | RESTCONF northbound API |
| 6653 | TCP      | OpenFlow 1.3 southbound (switch connections) |
| 8101 | SSH      | Karaf management console |

---

## Default Credentials

| Service | Username | Password |
|---------|----------|----------|
| RESTCONF | admin | admin |
| Karaf SSH | karaf | karaf |

---

## Troubleshooting

### ODL won't start / RESTCONF not responding
- ODL needs **60–120 seconds** to fully start. Be patient on first boot.
- Check logs: `docker compose logs -f`
- Ensure Docker has enough memory allocated (at least **2 GB** recommended for ODL).

### Mininet can't connect to ODL
- Verify ODL is fully started (RESTCONF responds).
- Check that port `6653` is reachable from the Mininet VM: `nc -zv 192.168.56.1 6653`
- Ensure VirtualBox Host-Only adapter is properly configured.
- Make sure no firewall is blocking port `6653` on the Windows host.

### Switches don't appear in topology
- Wait a few seconds after Mininet connects — ODL needs time to discover switches.
- Verify OpenFlow version: use `--switch ovs,protocols=OpenFlow13` in the `mn` command.
- Check ODL logs for OpenFlow handshake messages.

---

## License

MIT License.
