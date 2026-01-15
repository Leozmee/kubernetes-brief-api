#!/bin/bash

# Script de nettoyage des ressources Kubernetes
# Usage: ./cleanup.sh

set -e

NAMESPACE="gl-leo"

echo "=========================================="
echo "   Nettoyage des ressources"
echo "   Namespace: $NAMESPACE"
echo "=========================================="
echo ""

read -p "⚠️  Voulez-vous vraiment supprimer toutes les ressources du namespace $NAMESPACE ? (y/N) " -n 1 -r
echo ""

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "❌ Annulation du nettoyage."
    exit 0
fi

echo ""
echo "🗑️  Suppression des ressources..."
echo ""

# Supprimer dans l'ordre inverse
echo "1️⃣  Suppression de l'Ingress..."
kubectl delete -f 08-ingress.yaml --ignore-not-found=true

echo "2️⃣  Suppression des Services..."
kubectl delete -f 07-api-service.yaml --ignore-not-found=true
kubectl delete -f 04-mysql-service.yaml --ignore-not-found=true

echo "3️⃣  Suppression des Deployments..."
kubectl delete -f 06-api-deployment.yaml --ignore-not-found=true
kubectl delete -f 03-mysql-deployment.yaml --ignore-not-found=true

echo "4️⃣  Suppression du PVC..."
kubectl delete -f 02-mysql-pvc.yaml --ignore-not-found=true

echo "5️⃣  Suppression des ConfigMaps et Secrets..."
kubectl delete -f 05-api-configmap.yaml --ignore-not-found=true
kubectl delete -f 01-mysql-secret.yaml --ignore-not-found=true

echo "6️⃣  Suppression du Namespace..."
kubectl delete -f 00-namespace.yaml --ignore-not-found=true

echo ""
echo "✅ Nettoyage terminé !"
echo ""
echo "📊 Vérification:"
kubectl get all -n $NAMESPACE 2>/dev/null || echo "Le namespace $NAMESPACE n'existe plus."
echo ""
