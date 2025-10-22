# VAULT & CONSUL - PRODUCTION READY DEPLOYMENT
=============================================

Infrastructure HashiCorp Vault et Consul prête pour la production avec Docker.

## DEMARRAGE RAPIDE
----------------

Developpement (single node):
```
./scripts/setup-project.sh
docker-compose -f docker-compose.dev.yml up -d
./scripts/init-vault.sh
```

Production (multi-node):
./scripts/setup-project.sh
./scripts/generate-configs.sh --env production
docker-compose -f docker-compose.prod.yml up -d
./scripts/init-vault.sh

STRUCTURE
---------

scripts/ - Scripts d'automatisation
config/ - Templates de configuration
templates/ - Scripts de generation
examples/ - Exemples de deploiement

SCRIPTS PRINCIPAUX
------------------

Setup initial:
./scripts/setup-project.sh
Cree la structure de dossiers et les configurations de base.

Generation de configuration:
./scripts/generate-configs.sh [--env dev|prod|ha]
Genere les configurations specifiques a l'environnement.

Initialisation Vault:
./scripts/init-vault.sh
Initialise et configure Vault.

Sauvegarde/restauration:
./scripts/backup-vault.sh
./scripts/restore-vault.sh /backups/snapshot.snap

DEPLOIEMENTS SUPPORTES
----------------------

Single Node (Dev):
- 1 node Vault + 1 node Consul
- Pas de HA
- TLS optionnel

Multi-Node (Production):
- 3 nodes Vault + 3 nodes Consul
- HA avec Raft
- TLS obligatoire

HA Setup (Enterprise):
- Load balancing avec HAProxy
- Replication performance
- Monitoring avance

SECURITE
--------

Hooks Git:
./scripts/setup-git-hooks.sh
Empeche le commit de fichiers sensibles.

Generation TLS:
./scripts/tls/generate-tls.sh
Genere les certificats pour la production.

MONITORING
----------

Health checks:
./scripts/health-check.sh

Metriques:
- Prometheus endpoints actives
- Logs structures JSON
- Audit trails Vault

MAINTENANCE
-----------

Mise a jour:
docker-compose pull
docker-compose up -d

Scaling:
docker-compose scale vault-node=5 consul-server=5

DEPANNAGE
---------

Logs:
docker-compose logs vault-node1
docker-compose logs consul-server1

Statut:
vault status
consul members

Debug:
./scripts/health-check.sh --verbose

PERSONNALISATION
----------------

1. Modifier les templates dans config/
2. Regenerer avec ./scripts/generate-configs.sh
3. Redemarrer les services

LIENS UTILES
------------

- Documentation Vault: https://www.vaultproject.io/docs
- Documentation Consul: https://www.consul.io/docs
- Best Practices: https://learn.hashicorp.com/vault

ENVIRONNEMENTS SUPPORTES
------------------------

Development:
- Docker Compose simple
- Configuration basique
- Ideal pour tests

Production:
- Cluster HA
- TLS/SSL
- Sauvegardes automatisees

Enterprise:
- Load balancing
- Replication cross-DC
- Monitoring avance

CONFIGURATION
-------------

Fichiers de configuration:

config/vault/vault.hcl - Configuration Vault
config/consul/consul.hcl - Configuration Consul
config/haproxy/haproxy.cfg - Configuration load balancer

Variables d'environnement:
- .env.example - Template des variables
- .env - Variables actuelles (ne pas committer)

SECURITE AVANCEE
----------------

- Hooks Git pour bloquer les commits sensibles
- Certificats TLS auto-signes ou CA
- Policies Vault restrictives
- ACL Consul activees
- Audit logging

SAUVEGARDES
-----------

Sauvegardes automatisees:
- Snapshots Vault
- Etat Consul
- Configurations

Scripts:
./scripts/backup-vault.sh - Sauvegarde complete
./scripts/restore-vault.sh - Restauration

INTEGRATION
-----------

CI/CD:
- Scripts de deploiement
- Health checks
- Tests automatises

Monitoring:
- Prometheus metrics
- Health endpoints
- Log aggregation

Reseau:
- Configuration DNS
- Load balancing
- Firewall rules

SUPPORT
-------

Problemes courants:
- Consul: Verifier le quorum
- Vault: Etat sealed/unsealed
- Reseau: Connectivity entre nodes

Debug:
- Logs Docker
- Statut des services
- Verification reseau

Documentation:
- Commentaires dans les scripts
- Examples dans examples/
- Templates configurables

CONTRIBUTION
------------

Pour contribuer:
1. Fork le projet
2. Creer une branche feature
3. Tester les modifications
4. Soumettre une pull request

Pour signaler un probleme:
1. Verifier que le probleme n'existe pas deja
2. Creer une issue avec les etapes pour reproduire
3. Inclure les messages d'erreur

LICENCE
-------

MIT - Voir le fichier LICENSE pour plus de details.

ATTENTION: Ce projet est une base de depart. Adapter la configuration a votre environnement de production specifique.