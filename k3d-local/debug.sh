#!/bin/bash

echo "=== DIAGNOSTIC K3D ==="
echo ""

echo "1. Cluster K3d:"
k3d cluster list
echo ""

echo "2. Nodes Kubernetes:"
kubectl get nodes
echo ""

echo "3. Pods dans gl-leo:"
kubectl get pods -n gl-leo
echo ""

echo "4. Services dans gl-leo:"
kubectl get svc -n gl-leo
echo ""
utilisateur@utilisateur-ThinkPad-P53:~/Kubernetes$ source .venv/bin/activate
(.venv) utilisateur@utilisateur-ThinkPad-P53:~/Kubernetes$ ./validate.sh
==========================================
   Validation du déploiement
   Namespace: gl-leo
==========================================

🔍 Vérification du namespace...


echo "5. Ingress dans gl-leo:"
kubectl get ingress -n gl-leo
echo ""

echo "6. Events récents:"
kubectl get events -n gl-leo --sort-by='.lastTimestamp' | tail -10
echo ""

echo "7. Description de l'Ingress:"
kubectl describe ingress api-ingress -n gl-leo
echo ""
