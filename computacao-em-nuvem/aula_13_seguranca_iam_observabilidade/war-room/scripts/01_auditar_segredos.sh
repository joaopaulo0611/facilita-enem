#!/usr/bin/env bash
# PASSO 1 - Caca as Chaves: varredura de segredos em TODO o historico do Git (Desafio 1.1 / Item 3).
# EVIDENCIA EaD 4: print da varredura limpa do gitleaks.
#
# Usa o binario local se existir; senao, cai para o gitleaks via Docker (dispensa instalacao).
# Rode na RAIZ do repositorio do grupo.
set -uo pipefail

# Localiza a raiz do repositorio (funciona mesmo chamando de dentro de aula_13/.../scripts).
RAIZ="$(git rev-parse --show-toplevel 2>/dev/null || echo "$PWD")"
CONFIG="$(cd "$(dirname "$0")/.." && pwd)/.gitleaks.toml"

echo "===== Varredura de segredos no historico Git ====="
echo "Raiz do repositorio: $RAIZ"
echo "Config: $CONFIG"
echo

if command -v gitleaks >/dev/null 2>&1; then
  echo ">>> Usando binario local do gitleaks"
  gitleaks detect --config "$CONFIG" --source "$RAIZ" --verbose
  CODIGO=$?
else
  echo ">>> gitleaks local nao encontrado -> usando Docker (zricethezav/gitleaks:latest)"
  docker run --rm \
    -v "$RAIZ:/repo" \
    -v "$CONFIG:/repo/.gitleaks.toml:ro" \
    zricethezav/gitleaks:latest detect \
      --config="/repo/.gitleaks.toml" --source="/repo" --verbose
  CODIGO=$?
fi

echo
echo "===== RESULTADO ====="
if [ "$CODIGO" -eq 0 ]; then
  echo ">>> OK: nenhum segredo encontrado no historico. Tire o print desta tela (EaD 4)."
else
  echo ">>> ATENCAO: o gitleaks encontrou possiveis segredos (codigo $CODIGO)."
  echo ">>> Registre no Plano de Correcao (RELATORIO.md) a revogacao da chave e a limpeza"
  echo ">>> do historico com git-filter-repo ou BFG na consolidacao da EaD 4."
fi
exit "$CODIGO"
