#!/usr/bin/env bash

set -euo pipefail

KYVERNO_NAMESPACE="kyverno"

echo "=============================================="
echo " Kubernetes Policy Guard - Kyverno Cleanup"
echo "=============================================="
echo

echo "[1/5] Deleting Kyverno namespace..."

kubectl delete namespace "${KYVERNO_NAMESPACE}" \
    --ignore-not-found=true \
    --wait=true

echo
echo "[2/5] Removing remaining Kyverno CRDs..."

kubectl get crd -o name 2>/dev/null \
    | grep kyverno.io \
    | xargs -r kubectl delete

echo
echo "[3/5] Removing remaining Kyverno ClusterRoles..."

kubectl get clusterrole -o name 2>/dev/null \
    | grep kyverno \
    | xargs -r kubectl delete

echo
echo "[4/5] Removing remaining Kyverno ClusterRoleBindings..."

kubectl get clusterrolebinding -o name 2>/dev/null \
    | grep kyverno \
    | xargs -r kubectl delete

echo
echo "[5/5] Removing Kyverno webhooks..."

kubectl get validatingwebhookconfiguration -o name 2>/dev/null \
    | grep kyverno \
    | xargs -r kubectl delete

kubectl get mutatingwebhookconfiguration -o name 2>/dev/null \
    | grep kyverno \
    | xargs -r kubectl delete

echo
echo "=============================================="
echo " Final verification"
echo "=============================================="

echo
echo "Namespace:"
kubectl get namespace kyverno 2>/dev/null || true

echo
echo "CRDs:"
kubectl get crd 2>/dev/null | grep kyverno.io || true

echo
echo "ClusterRoles:"
kubectl get clusterrole 2>/dev/null | grep kyverno || true

echo
echo "ClusterRoleBindings:"
kubectl get clusterrolebinding 2>/dev/null | grep kyverno || true

echo
echo "Webhooks:"
kubectl get validatingwebhookconfiguration,mutatingwebhookconfiguration 2>/dev/null \
    | grep kyverno || true

echo
echo "=============================================="
echo " Kyverno cleanup completed"
echo "=============================================="
