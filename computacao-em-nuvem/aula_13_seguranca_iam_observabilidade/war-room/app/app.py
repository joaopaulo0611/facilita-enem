# Aula 13 - Radar ENEM (app do laboratorio "Operacao Blindagem & War Room")
#
# Versao enxuta da API do Radar ENEM, preparada para os desafios da aula:
#   - /health        -> usada pelo HEALTHCHECK, pelo teste de carga e pelo Chaos Engineering.
#   - /              -> rota principal (2xx) usada na rajada de carga.
#   - /status        -> expoe configuracao NAO sensivel (nunca segredos).
#   - /erro          -> gera 500 proposital (para comprovar observabilidade sob erro - Item 5).
#
# IMPORTANTE (Desafio 1.1 / Item 3 - Gestao de Segredos):
#   Nenhuma senha, token ou URI de banco fica escrita no codigo. Tudo vem de variavel
#   de ambiente, que por sua vez vem do .env (NAO versionado) ou do cofre em producao.

import logging
import os
import sys

from flask import Flask, jsonify

# Log estruturado em stdout -> capturado por "docker logs" (evidencia de observabilidade).
logging.basicConfig(
    level=logging.INFO,
    stream=sys.stdout,
    format="%(asctime)s | %(levelname)s | radar-enem | %(message)s",
)
log = logging.getLogger("radar-enem")

app = Flask(__name__)

AMBIENTE = os.getenv("AMBIENTE", "desenvolvimento")
REGIAO = os.getenv("REGIAO", "Brasil")
VERSAO = os.getenv("VERSAO", "v4")

# Segredos: lidos do ambiente, NUNCA com valor padrao real embutido no codigo.
# A app funciona sem eles no laboratorio; em producao viriam de um cofre de segredos.
DATABASE_URL = os.getenv("DATABASE_URL")  # ex.: postgresql://user:pass@db:5432/radar
SECRET_KEY = os.getenv("SECRET_KEY")


@app.route("/")
def home():
    log.info("GET / -> 200")
    return jsonify(
        {
            "projeto": "Radar ENEM",
            "disciplina": "Computacao em Nuvem",
            "status": "online",
            "ambiente": AMBIENTE,
            "versao": VERSAO,
        }
    )


@app.route("/health")
def health():
    # Nao expoe segredos: apenas sinaliza se as variaveis esperadas foram injetadas.
    return (
        jsonify(
            {
                "status": "healthy",
                "servico": "radar-enem",
                "versao": VERSAO,
                "db_configurado": DATABASE_URL is not None,
                "secret_configurado": SECRET_KEY is not None,
            }
        ),
        200,
    )


@app.route("/status")
def status():
    # Expoe SOMENTE configuracao nao sensivel. Segredos jamais aparecem aqui.
    return jsonify(
        {
            "projeto": "Radar ENEM",
            "versao": VERSAO,
            "status": "funcionando",
            "ambiente": AMBIENTE,
            "regiao": REGIAO,
        }
    )


@app.route("/nota/<int:nota>")
def consultar_nota(nota):
    classificacao = "acima de 600" if nota >= 600 else "abaixo de 600"
    return jsonify({"nota": nota, "classificacao": classificacao})


@app.route("/erro")
def erro():
    # Rota proposital de falha: gera 5xx e um log de ERRO real para a "caca a erros" (Item 5).
    log.error("GET /erro -> 500 (falha proposital para evidencia de observabilidade)")
    return jsonify({"erro": "falha interna simulada", "codigo": 500}), 500


if __name__ == "__main__":
    log.info("Radar ENEM %s subindo em 0.0.0.0:5000 (ambiente=%s)", VERSAO, AMBIENTE)
    app.run(host="0.0.0.0", port=5000)
