#!/bin/bash

# Script de déploiement pour K3d (Kubernetes in Docker)
# Usage: ./deploy-k3d.sh

set -e  # Arrêter en cas d'erreur

NAMESPACE="gl-leo"
CLUSTER_NAME="gl-leo-cluster"

echo "=========================================="
echo "   Déploiement sur K3d"
echo "   Namespace: $NAMESPACE"
echo "   Cluster: $CLUSTER_NAME"
echo "=========================================="
echo ""

# Vérifier que k3d est installé
if ! command -v k3d &> /dev/null; then
    echo "❌ K3d n'est pas installé."
    echo "   Installez-le avec:"
    echo "   curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash"
    exit 1
fi

# Vérifier que kubectl est installé
if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl n'est pas installé."
    echo "   Installez-le avec:"
    echo "   sudo snap install kubectl --classic"
    exit 1
fi

# Vérifier si le cluster existe
echo "🔍 Vérification du cluster K3d..."
if ! k3d cluster list | grep -q "$CLUSTER_NAME"; then
    echo "🚀 Création du cluster K3d..."
    echo "   Nom: $CLUSTER_NAME"
    echo "   Port mapping: 8080:80 (HTTP)"
    echo ""

    # Créer le cluster avec port mapping pour l'Ingress
    k3d cluster create $CLUSTER_NAME \
        --port "8080:80@loadbalancer" \
        --port "8443:443@loadbalancer" \
        --agents 2

    echo "✅ Cluster K3d créé avec succès"
    echo "⏳ Attente que le cluster soit prêt (10 secondes)..."
    sleep 10
else
    echo "✅ Cluster K3d '$CLUSTER_NAME' existe déjà"

    # S'assurer que le contexte est correct
    k3d kubeconfig merge $CLUSTER_NAME --kubeconfig-switch-context
fi
echo ""

# Vérifier que le cluster est accessible
echo "🔍 Vérification de la connexion au cluster..."
if ! kubectl cluster-info &> /dev/null; then
    echo "❌ Impossible de se connecter au cluster."
    echo "   Essayez: k3d kubeconfig merge $CLUSTER_NAME --kubeconfig-switch-context"
    exit 1
fi
echo "✅ Connecté au cluster"
echo ""

# Vérifier les nodes
echo "📊 Nodes du cluster:"
kubectl get nodes
echo ""

# Déployer les ressources dans l'ordre
echo "📦 Déploiement des ressources Kubernetes..."
echo ""

echo "1️⃣  Création du namespace..."
kubectl apply -f 00-namespace.yaml
echo ""

echo "2️⃣  Création des Secrets..."
kubectl apply -f 01-mysql-secret.yaml
echo ""

echo "3️⃣  Création des ConfigMaps..."
kubectl apply -f 05-api-configmap.yaml
echo ""

echo "4️⃣  Création du PersistentVolumeClaim..."
kubectl apply -f 02-mysql-pvc.yaml
echo ""

echo "5️⃣  Déploiement de MySQL..."
kubectl apply -f 03-mysql-deployment.yaml
kubectl apply -f 04-mysql-service.yaml
echo ""

echo "⏳ Attente du démarrage de MySQL (30 secondes)..."
sleep 30
echo ""

echo "6️⃣  Déploiement de l'API..."
kubectl apply -f 06-api-deployment.yaml
kubectl apply -f 07-api-service.yaml
echo ""

echo "7️⃣  Configuration de l'Ingress..."
kubectl apply -f 08-ingress.yaml
echo ""

# Attendre que les pods soient prêts
echo "⏳ Attente que tous les pods soient prêts..."
kubectl wait --for=condition=ready pod -l app=mysql -n $NAMESPACE --timeout=120s || true
kubectl wait --for=condition=ready pod -l app=api -n $NAMESPACE --timeout=120s || true
echo ""

# Afficher l'état du déploiement
echo "=========================================="
echo "   État du déploiement"
echo "=========================================="
echo ""

echo "📊 Pods:"
kubectl get pods -n $NAMESPACE
echo ""

echo "🌐 Services:"
kubectl get svc -n $NAMESPACE
echo ""

echo "🚪 Ingress:"
kubectl get ingress -n $NAMESPACE
echo ""

echo "=========================================="
echo "   ✅ Déploiement réussi !"
echo "=========================================="
echo ""
echo "🌐 Votre API est accessible à:"
echo "   http://localhost:8080/gl-leo/health"
echo "   http://localhost:8080/gl-leo/clients"
echo ""
echo "🧪 Pour tester:"
echo "   curl http://localhost:8080/gl-leo/health"
echo "   curl http://localhost:8080/gl-leo/clients"
echo ""
echo "📝 Pour voir les logs de l'API:"
echo "   kubectl logs -f -n $NAMESPACE -l app=api"
echo ""
echo "🛠️  Commandes utiles:"
echo "   k3d cluster list                    # Lister les clusters"
echo "   k3d cluster stop $CLUSTER_NAME      # Arrêter le cluster"
echo "   k3d cluster start $CLUSTER_NAME     # Démarrer le cluster"
echo "   k3d cluster delete $CLUSTER_NAME    # Supprimer le cluster"
echo ""
