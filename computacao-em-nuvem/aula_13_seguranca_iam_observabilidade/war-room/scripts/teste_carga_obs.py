#!/usr/bin/env python3
"""Aula 13 - Rajada concorrente mista (Desafio 2.1 / Item 5).

Gera 200 requisicoes em 10 threads misturando respostas 2xx e 4xx/5xx para
comprovar que o Radar ENEM e observavel sob pressao. Usa SOMENTE a biblioteca
padrao do Python (sem dependencias externas).

Rotas escolhidas para o Radar ENEM:
  /        -> 200 (rota principal)
  /health  -> 200 (usada pelo healthcheck)
  /erro    -> 500 (falha proposital => evidencia de log de erro)
  /rota-inexistente-404 -> 404

Uso:
  python3 teste_carga_obs.py
  BASE_URL=http://localhost:5000 python3 teste_carga_obs.py
"""
import os
import statistics
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor

BASE_URL = os.getenv("BASE_URL", "http://localhost:5000")  # troque pela URL/porta do grupo
ROTAS = ["/", "/health", "/erro", "/rota-inexistente-404"]
TOTAL = int(os.getenv("TOTAL_REQS", "200"))
THREADS = int(os.getenv("THREADS", "10"))


def chamar(i):
    rota = ROTAS[i % len(ROTAS)]
    t0 = time.perf_counter()
    try:
        with urllib.request.urlopen(BASE_URL + rota, timeout=5) as r:
            return (r.status, (time.perf_counter() - t0) * 1000)
    except urllib.error.HTTPError as e:
        return (e.code, (time.perf_counter() - t0) * 1000)
    except Exception:
        return (0, (time.perf_counter() - t0) * 1000)


def main():
    print(f">>> Alvo: {BASE_URL} | {TOTAL} requisicoes / {THREADS} threads")
    with ThreadPoolExecutor(max_workers=THREADS) as ex:
        resultados = list(ex.map(chamar, range(TOTAL)))

    status_count = {}
    tempos = sorted(t for _, t in resultados)
    for code, _ in resultados:
        status_count[code] = status_count.get(code, 0) + 1

    p95 = tempos[int(len(tempos) * 0.95)]
    # Agrupa por familia para o quadro do relatorio (2xx / 4xx / 5xx / falha).
    familias = {"2xx": 0, "4xx": 0, "5xx": 0, "falha(0)": 0}
    for code, qtd in status_count.items():
        if code == 0:
            familias["falha(0)"] += qtd
        elif 200 <= code < 300:
            familias["2xx"] += qtd
        elif 400 <= code < 500:
            familias["4xx"] += qtd
        elif 500 <= code < 600:
            familias["5xx"] += qtd

    print("Status HTTP (detalhado):", status_count)
    print("Status HTTP (familias): ", familias)
    print(
        f"Media: {statistics.mean(tempos):.1f} ms | "
        f"p95: {p95:.1f} ms | Max: {max(tempos):.1f} ms"
    )


if __name__ == "__main__":
    main()
