# Architecture Kubernetes - Brief API

## Structure du projet

```
Kubernetes/
├── k3d-local/              # Configuration pour développement local avec K3d
│   ├── 00-namespace.yaml
│   ├── 01-mysql-secret.yaml
│   ├── 02-mysql-pvc.yaml
│   ├── 03-mysql-deployment.yaml
│   ├── 04-mysql-service.yaml
│   ├── 05-api-configmap.yaml
│   ├── 06-api-deployment.yaml
│   ├── 07-api-service.yaml
│   ├── 08-ingress.yaml
│   ├── 09-traefik-middleware.yaml
│   └── deploy-k3d.sh
│
├── azure-aks/              # Configuration pour production Azure AKS
│   ├── 00-namespace.yaml
│   ├── 01-mysql-secret.yaml
│   ├── 02-mysql-pvc.yaml
│   ├── 03-mysql-deployment.yaml
│   ├── 04-mysql-service.yaml
│   ├── 05-api-configmap.yaml
│   ├── 06-api-deployment.yaml
│   ├── 07-api-service.yaml
│   └── 08-ingress.yaml
│
├── TEACHING-K8S_dummy_api/  # Code source de l'API
├── TEACHING-K8S_dummy_db/   # Scripts MySQL
```

## Différences entre les environnements

### K3d Local (développement)
- **Ingress Controller**: Traefik (par défaut avec K3d)
- **Image Docker**: `deuxfleurs/bref-one:latest`
- **URL**: `http://localhost:8080/gl-leo/`
- **ROOT_PATH**: Configuré avec middleware Traefik
- **Stockage**: PVC avec `local-path` (K3d default)

### Azure AKS (production)
- **Ingress Controller**: NGINX
- **Image Docker**: `sengsathit/brief-api:latest` (à créer)
- **URL**: `http://4.251.145.205/gl-leo/`
- **ROOT_PATH**: `/gl-leo` via ConfigMap + NGINX rewrite
- **Stockage**: PVC avec `managed-premium` (Azure Disk)

## Déploiement

### Développement local (K3d)

```bash
# Depuis le dossier k3d-local/
cd k3d-local/

# Créer le cluster k3d (si pas déjà fait)
k3d cluster create gl-leo-cluster --servers 1 --agents 2 -p "8080:80@loadbalancer"

# Déployer tous les manifests
kubectl apply -f .

# Vérifier le déploiement
kubectl get all -n gl-leo

# Tester l'API
curl http://localhost:8080/gl-leo/health
curl http://localhost:8080/gl-leo/clients
```

### Production Azure AKS

```bash
# Depuis le dossier azure-aks/

# 1. Se connecter à Azure et créer le cluster AKS (si pas déjà fait)
az login
az aks create --resource-group <RG_NAME> --name <CLUSTER_NAME> --node-count 2

# 2. Se connecter au cluster
az aks get-credentials --resource-group <RG_NAME> --name <CLUSTER_NAME>

# 3. Installer NGINX Ingress Controller
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.8.1/deploy/static/provider/cloud/deploy.yaml

# 4. Déployer l'application
kubectl apply -f .

# 5. Récupérer l'IP publique de l'Ingress
kubectl get ingress -n gl-leo

# 6. Tester l'API
curl http://<EXTERNAL-IP>/gl-leo/health
curl http://<EXTERNAL-IP>/gl-leo/clients
```

## Endpoints de l'API

| Endpoint | Méthode | Description |
|----------|---------|-------------|
| `/gl-leo/health` | GET | Health check |
| `/gl-leo/clients` | GET | Liste tous les clients |
| `/gl-leo/clients` | POST | Créer un nouveau client |
| `/gl-leo/clients/{id}` | GET | Récupérer un client par ID |
| `/gl-leo/clients/{id}` | DELETE | Supprimer un client |

## Configuration des secrets

**IMPORTANT**: Avant de déployer, modifiez les secrets dans `01-mysql-secret.yaml` :

```yaml
data:
  mysql-root-password: <votre-valeur-base64>
  mysql-database: <votre-valeur-base64>
  mysql-user: <votre-valeur-base64>
  mysql-password: <votre-valeur-base64>
```

Pour encoder en base64 :
```bash
echo -n "votre-valeur" | base64
```

## Troubleshooting

### Logs des pods
```bash
kubectl logs -n gl-leo deployment/api-deployment
kubectl logs -n gl-leo deployment/mysql-deployment
```

### Détails d'un pod
```bash
kubectl describe pod -n gl-leo <pod-name>
```

### Tester la connexion interne
```bash
kubectl run -it --rm debug --image=curlimages/curl --restart=Never -n gl-leo -- sh
# Dans le pod :
curl http://api-svc:8000/health
```
