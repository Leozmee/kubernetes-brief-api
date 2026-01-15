#!/bin/bash

# Script de validation du déploiement
# Usage: ./validate.sh

NAMESPACE="gl-leo"

echo "=========================================="
echo "   Validation du déploiement"
echo "   Namespace: $NAMESPACE"
echo "=========================================="
echo ""

# Vérifier que le namespace existe
echo "🔍 Vérification du namespace..."
if kubectl get namespace $NAMESPACE &> /dev/null; then
    echo "✅ Namespace '$NAMESPACE' existe"
else
    echo "❌ Namespace '$NAMESPACE' n'existe pas"
    exit 1
fi
echo ""

# Vérifier les secrets
echo "🔍 Vérification des Secrets..."
if kubectl get secret mysql-secret -n $NAMESPACE &> /dev/null; then
    echo "✅ Secret 'mysql-secret' existe"
else
    echo "❌ Secret 'mysql-secret' manquant"
fi
echo ""

# Vérifier les ConfigMaps
echo "🔍 Vérification des ConfigMaps..."
if kubectl get configmap api-config -n $NAMESPACE &> /dev/null; then
    echo "✅ ConfigMap 'api-config' existe"
else
    echo "❌ ConfigMap 'api-config' manquant"
fi
echo ""

# Vérifier le PVC
echo "🔍 Vérification du PersistentVolumeClaim..."
PVC_STATUS=$(kubectl get pvc mysql-pvc -n $NAMESPACE -o jsonpath='{.status.phase}' 2>/dev/null)
if [ "$PVC_STATUS" == "Bound" ]; then
    echo "✅ PVC 'mysql-pvc' est Bound"
elif [ -z "$PVC_STATUS" ]; then
    echo "❌ PVC 'mysql-pvc' n'existe pas"
else
    echo "⚠️  PVC 'mysql-pvc' existe mais n'est pas Bound (Status: $PVC_STATUS)"
fi
echo ""

# Vérifier les Deployments
echo "🔍 Vérification des Deployments..."

MYSQL_READY=$(kubectl get deployment mysql-deployment -n $NAMESPACE -o jsonpath='{.status.readyReplicas}' 2>/dev/null)
if [ "$MYSQL_READY" == "1" ]; then
    echo "✅ MySQL Deployment est prêt (1/1)"
else
    echo "❌ MySQL Deployment n'est pas prêt ($MYSQL_READY/1)"
fi

API_READY=$(kubectl get deployment api-deployment -n $NAMESPACE -o jsonpath='{.status.readyReplicas}' 2>/dev/null)
if [ "$API_READY" == "2" ]; then
    echo "✅ API Deployment est prêt (2/2)"
else
    echo "❌ API Deployment n'est pas prêt ($API_READY/2)"
fi
echo ""

# Vérifier les Services
echo "🔍 Vérification des Services..."
if kubectl get svc mysql-svc -n $NAMESPACE &> /dev/null; then
    echo "✅ Service 'mysql-svc' existe"
else
    echo "❌ Service 'mysql-svc' manquant"
fi

if kubectl get svc api-svc -n $NAMESPACE &> /dev/null; then
    echo "✅ Service 'api-svc' existe"
else
    echo "❌ Service 'api-svc' manquant"
fi
echo ""

# Vérifier l'Ingress
echo "🔍 Vérification de l'Ingress..."
INGRESS_IP=$(kubectl get ingress api-ingress -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
if [ -z "$INGRESS_IP" ]; then
    echo "⚠️  Ingress 'api-ingress' existe mais n'a pas encore d'IP"
else
    echo "✅ Ingress 'api-ingress' a l'IP: $INGRESS_IP"
fi
echo ""

# Afficher l'état des pods
echo "=========================================="
echo "   État des Pods"
echo "=========================================="
kubectl get pods -n $NAMESPACE
echo ""

# Test de connectivité si l'Ingress a une IP
if [ ! -z "$INGRESS_IP" ]; then
    echo "=========================================="
    echo "   Tests de connectivité"
    echo "=========================================="
    echo ""

    echo "🧪 Test du endpoint /health..."
    if curl -s -o /dev/null -w "%{http_code}" http://$INGRESS_IP/gl-leo/health | grep -q "200"; then
        echo "✅ Endpoint /health répond (200 OK)"
    else
        echo "❌ Endpoint /health ne répond pas correctement"
    fi

    echo "🧪 Test du endpoint /clients..."
    if curl -s -o /dev/null -w "%{http_code}" http://$INGRESS_IP/gl-leo/clients | grep -q "200"; then
        echo "✅ Endpoint /clients répond (200 OK)"
    else
        echo "❌ Endpoint /clients ne répond pas correctement"
    fi

    echo ""
    echo "🌐 URLs de test:"
    echo "   curl http://$INGRESS_IP/gl-leo/health"
    echo "   curl http://$INGRESS_IP/gl-leo/clients"
fi

echo ""
echo "=========================================="
echo "   Fin de la validation"
echo "=========================================="
