#!/usr/bin/env bash
# PASSO 4 - Teste de Intrusao de Portas e Camadas Docker (Desafio 1.2 / Itens 1 e 2).
# EVIDENCIA EaD 4: print de portas/redes + camadas da imagem + teste negativo BLOQUEADO.
set -uo pipefail   # sem -e: o teste negativo depende de uma conexao que DEVE falhar

IMAGEM="${1:-radar-enem:v4}"

echo "===== (1) Portas publicadas e redes Docker ====="
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
echo
docker network ls
echo

echo "===== (2) Caca a segredos nas camadas da imagem ($IMAGEM) ====="
if docker image inspect "$IMAGEM" >/dev/null 2>&1; then
  # Procura ATRIBUICAO de segredo gravada numa camada (ex.: SECRET=valor, PASSWORD=valor,
  # TOKEN=valor, API_KEY=valor) ou uma chave de acesso AWS (AKIA/ASIA + 16 chars).
  # Evita falsos positivos da imagem base oficial do Python, que legitimamente traz
  # 'ENV GPG_KEY=...' (chave PUBLICA de verificacao, nao e segredo) e pacotes como
  # 'libssl-dev' no apt-get (a palavra "ssl" nao e credencial).
  ACHADOS="$(docker history --no-trunc "$IMAGEM" \
    | grep -ivE "GPG_KEY|libssl-dev|openssl|ssl-dev" \
    | grep -iE "(password|passwd|secret|token|api[_-]?key|aws_secret)=[^ '\"]+|(AKIA|ASIA)[A-Z0-9]{16}" || true)"
  if [ -n "$ACHADOS" ]; then
    echo "$ACHADOS"
    echo ">>> ATENCAO: possivel segredo encontrado nas camadas! Refatore o Dockerfile."
  else
    echo ">>> OK: nenhuma credencial encontrada nas camadas da imagem."
    echo "    (A imagem base do Python traz 'ENV GPG_KEY=' publico e 'libssl-dev'; nao sao segredos.)"
  fi
else
  echo ">>> Imagem $IMAGEM nao encontrada. Rode 'docker compose up -d --build' antes."
fi
echo

echo "===== (3) Teste negativo: acesso externo ao banco 5432 (esperado: BLOQUEADO) ====="
python3 -c "import socket; s=socket.socket(); s.settimeout(2); print('ABERTO (FALHA!)' if s.connect_ex(('127.0.0.1', 5432))==0 else 'BLOQUEADO (OK)')"
echo "----- idem para o cache 6379 -----"
python3 -c "import socket; s=socket.socket(); s.settimeout(2); print('ABERTO (FALHA!)' if s.connect_ex(('127.0.0.1', 6379))==0 else 'BLOQUEADO (OK)')"
echo

echo "===== (3b) Confirmacao de rede interna (Internal: true na radar-back) ====="
docker network inspect radar-war-room_radar-back --format '  radar-back -> Internal={{.Internal}}' 2>/dev/null \
  || echo "  (suba a stack com docker compose up -d para inspecionar a rede)"
echo
echo ">>> Se o banco/cache aparecerem ABERTO (FALHA!), remova 'ports: 5432/6379' do compose."
