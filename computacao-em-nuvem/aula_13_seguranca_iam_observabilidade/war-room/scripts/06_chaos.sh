#!/usr/bin/env bash
# PASSO 6 - Engenharia do Caos: "O Radar ENEM Caiu!" (Desafio 2.2 / Itens 5 e 6).
# EVIDENCIA EaD 5: relatorio do incidente com causa raiz (logs/inspect) e MTTR.
#
# Modo plantao SRE guiado. Subcomandos:
#   falha A|B|C   -> injeta UMA falha (quem sabota roda; o plantonista NAO deve ver o comando)
#   diagnosticar  -> coleta status/logs/sinal de memoria SEM recuperar (Regra de Ouro)
#   recuperar     -> reconecta/despausa/inicia o servico e mede o MTTR ate /health=200
#
# Uso:
#   bash scripts/06_chaos.sh falha B
#   bash scripts/06_chaos.sh diagnosticar
#   bash scripts/06_chaos.sh recuperar
set -uo pipefail

CONTAINER="radar-enem"
REDE_FRONT="radar-war-room_radar-front"
URL="http://localhost:5000/health"
MARCADOR="/tmp/radar_chaos_inicio"

injetar() {
  case "${1:-}" in
    A|a)
      echo ">>> Falha A (queda de rede / 502): desconectando $CONTAINER da rede frontal..."
      docker network disconnect "$REDE_FRONT" "$CONTAINER" && echo "feito." ;;
    B|b)
      echo ">>> Falha B (congelamento / timeout): pausando $CONTAINER..."
      docker pause "$CONTAINER" && echo "feito." ;;
    C|c)
      echo ">>> Falha C (crash / OOM): parando $CONTAINER..."
      docker stop "$CONTAINER" && echo "feito." ;;
    *)
      echo "Uso: bash scripts/06_chaos.sh falha A|B|C"; exit 1 ;;
  esac
  date +%s > "$MARCADOR"   # marca t0 da deteccao para o MTTR
  echo ">>> Cronometro do incidente iniciado. Plantonista: rode 'diagnosticar' (NAO recupere ainda)."
}

diagnosticar() {
  echo "===== DETECTAR ====="
  echo "--- curl -i $URL ---"
  curl -si --max-time 4 "$URL" | sed -n '1,6p' || echo "(sem resposta: servico indisponivel)"
  echo
  echo "--- docker ps (servicos no ar) ---"
  docker ps --format "table {{.Names}}\t{{.Status}}"
  echo
  echo "===== INVESTIGAR (antes de qualquer acao corretiva) ====="
  echo "--- docker ps -a ---"
  docker ps -a --filter "name=$CONTAINER" --format "table {{.Names}}\t{{.Status}}"
  echo
  echo "--- docker logs --tail 30 ---"
  docker logs --tail 30 "$CONTAINER" 2>&1 || true
  echo
  echo "--- docker inspect (estado / OOM / exit code) ---"
  docker inspect --format 'Status={{.State.Status}} | OOMKilled={{.State.OOMKilled}} | ExitCode={{.State.ExitCode}} | Paused={{.State.Paused}}' "$CONTAINER" 2>/dev/null || true
  echo
  echo "--- redes conectadas ao container ---"
  docker inspect --format 'Networks={{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$CONTAINER" 2>/dev/null || true
  echo
  echo ">>> Registre no RELATORIO.md: qual a causa raiz e qual linha acima comprovou o diagnostico."
}

recuperar() {
  echo "===== RECUPERAR ====="
  # Tenta as tres recuperacoes possiveis; so a que corresponde a falha injetada tera efeito.
  docker unpause "$CONTAINER" 2>/dev/null && echo "despausado." || true
  docker start "$CONTAINER" 2>/dev/null && echo "iniciado." || true
  docker network connect "$REDE_FRONT" "$CONTAINER" 2>/dev/null && echo "reconectado a rede frontal." || true

  echo
  echo "===== VALIDAR (aguardando HTTP 200 em $URL) ====="
  OK=0
  for _ in $(seq 1 30); do
    if curl -s --max-time 3 -o /dev/null -w '%{http_code}' "$URL" | grep -q '^200$'; then
      OK=1; break
    fi
    sleep 1
  done

  if [ "$OK" -eq 1 ]; then
    echo ">>> /health retornou 200: servico recuperado."
  else
    echo ">>> AINDA indisponivel apos 30s. Rode 'diagnosticar' novamente."
  fi

  if [ -f "$MARCADOR" ]; then
    T0="$(cat "$MARCADOR")"; T1="$(date +%s)"
    echo ">>> MTTR (deteccao -> recuperacao): $((T1 - T0)) segundos."
    rm -f "$MARCADOR"
  fi
}

case "${1:-}" in
  falha)        injetar "${2:-}" ;;
  diagnosticar) diagnosticar ;;
  recuperar)    recuperar ;;
  *)
    echo "Uso:"
    echo "  bash scripts/06_chaos.sh falha A|B|C   # sabotador injeta a falha"
    echo "  bash scripts/06_chaos.sh diagnosticar  # plantonista investiga (NAO recupera)"
    echo "  bash scripts/06_chaos.sh recuperar     # plantonista recupera e mede o MTTR"
    ;;
esac
