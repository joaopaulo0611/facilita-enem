#!/usr/bin/env bash
# PASSO FINAL - derruba a stack da Aula 13 e limpa artefatos do laboratorio.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

echo "===== Derrubando a stack (containers + rede) ====="
docker compose down "$@"   # use "99_limpar.sh -v" para apagar tambem os volumes

echo
echo "===== Removendo artefatos temporarios ====="
rm -f /tmp/radar_chaos_inicio
rm -f "$(git rev-parse --show-toplevel)/teste_vazamento.txt" 2>/dev/null || true
echo ">>> Limpeza concluida."
