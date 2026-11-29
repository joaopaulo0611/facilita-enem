#!/usr/bin/env bash
# PASSO 5 - Telemetria sob rajada de carga + caca a erros (Desafio 2.1 / Item 5).
# EVIDENCIA EaD 5: docker stats (repouso x carga), distribuicao 2xx/4xx/5xx+p95 e logs reais.
set -uo pipefail
cd "$(dirname "$0")" || exit 1

CONTAINER="${1:-radar-enem}"

echo "===== (1) Linha de base - consumo em REPOUSO ====="
docker stats --no-stream "$CONTAINER" || {
  echo ">>> Container '$CONTAINER' nao encontrado. Rode 'docker compose up -d --build' antes."; exit 1; }
echo

echo "===== (2) Disparando a rajada mista (200 reqs / 10 threads) em segundo plano ====="
python3 teste_carga_obs.py &
CARGA_PID=$!
sleep 1   # da tempo da carga comecar para o stats pegar o pico

echo
echo "===== (3) docker stats DURANTE a carga ====="
docker stats --no-stream "$CONTAINER"

# Espera a rajada terminar e imprimir o resumo (status HTTP + latencia).
wait "$CARGA_PID"
echo

echo "===== (4) Logs reais apos a rajada (sucesso + erro) ====="
docker logs --tail 50 "$CONTAINER"
echo
echo ">>> Preencha o quadro comparativo do RELATORIO.md (repouso x carga) com os numeros acima."
