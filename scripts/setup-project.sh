#!/usr/bin/env bash

set -euo pipefail

# ============================================================
# Kubernetes Policy Guard
# Kyverno Installation Script
#
# Purpose:
#   Install Kyverno using server-side apply and verify that
#   all Kyverno controllers become ready.
#
# Important:
#   This script does NOT delete existing Kyverno resources.
#   Use cleanup.sh when you intentionally want a fresh install.
# ============================================================

KYVERNO_VERSION="${KYVERNO_VERSION:-v1.15.2}"
KYVERNO_NAMESPACE="kyverno"
KYVERNO_MANIFEST="https://github.com/kyverno/kyverno/releases/download/${KYVERNO_VERSION}/install.yaml"

echo "=============================================="
echo " Kubernetes Policy Guard - Kyverno Setup"
echo "=============================================="
echo
echo "Kyverno version : ${KYVERNO_VERSION}"
echo "Namespace       : ${KYVERNO_NAMESPACE}"
echo

# ------------------------------------------------------------
# 1. Check Kubernetes connectivity
# ------------------------------------------------------------

echo "[1/5] Checking Kubernetes cluster..."

if ! kubectl cluster-info >/dev/null 2>&1; then
    echo "ERROR: Cannot connect to Kubernetes cluster."
    exit 1
fi

echo "Kubernetes cluster: OK"
echo

# ------------------------------------------------------------
# 2. Create Kyverno namespace
# ------------------------------------------------------------

echo "[2/5] Checking Kyverno namespace..."

if kubectl get namespace "${KYVERNO_NAMESPACE}" >/dev/null 2>&1; then
    echo "Namespace '${KYVERNO_NAMESPACE}' already exists."
else
    kubectl create namespace "${KYVERNO_NAMESPACE}"
    echo "Namespace '${KYVERNO_NAMESPACE}' created."
fi

echo

# ------------------------------------------------------------
# 3. Install Kyverno using SERVER-SIDE APPLY
# ------------------------------------------------------------

echo "[3/5] Installing Kyverno ${KYVERNO_VERSION}..."

echo "Manifest:"
echo "${KYVERNO_MANIFEST}"
echo

kubectl apply \
    --server-side \
    -f "${KYVERNO_MANIFEST}"

echo
echo "Kyverno resources applied successfully."
echo

# ------------------------------------------------------------
# 4. Wait for Kyverno deployments
# ------------------------------------------------------------

echo "[4/5] Waiting for Kyverno controllers..."

DEPLOYMENTS=(
    "kyverno-admission-controller"
    "kyverno-background-controller"
    "kyverno-cleanup-controller"
    "kyverno-reports-controller"
)

for deployment in "${DEPLOYMENTS[@]}"; do

    echo
    echo "Waiting for ${deployment}..."

    if ! kubectl wait \
        --for=condition=Available \
        "deployment/${deployment}" \
        -n "${KYVERNO_NAMESPACE}" \
        --timeout=180s; then

        echo
        echo "ERROR: ${deployment} did not become ready."
        echo
        echo "Current Kyverno pods:"
        kubectl get pods -n "${KYVERNO_NAMESPACE}" -o wide || true

        echo
        echo "Deployment status:"
        kubectl get deployment \
            -n "${KYVERNO_NAMESPACE}" || true

        echo
        echo "Recent Kyverno events:"
        kubectl get events \
            -n "${KYVERNO_NAMESPACE}" \
            --sort-by=.lastTimestamp | tail -50 || true

        echo
        echo "Pod descriptions:"
        kubectl describe pods \
            -n "${KYVERNO_NAMESPACE}" || true

        exit 1
    fi

    echo "${deployment}: Ready"
done

echo

# ------------------------------------------------------------
# 5. Final verification
# ------------------------------------------------------------

echo "[5/5] Final Kyverno verification..."
echo

echo "=== Kyverno Pods ==="
kubectl get pods -n "${KYVERNO_NAMESPACE}" -o wide

echo
echo "=== Kyverno Deployments ==="
kubectl get deployments -n "${KYVERNO_NAMESPACE}"

echo
echo "=== Kyverno CRDs ==="
kubectl get crd | grep kyverno.io || true

echo
echo "=== Kyverno Webhooks ==="
kubectl get validatingwebhookconfiguration,mutatingwebhookconfiguration \
    | grep kyverno || true

echo
echo "=============================================="
echo " Kyverno installation completed successfully"
echo "=============================================="
