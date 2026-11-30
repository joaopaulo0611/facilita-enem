const umaCasa = new Intl.NumberFormat('pt-BR', { minimumFractionDigits: 1, maximumFractionDigits: 1 })
const inteiro = new Intl.NumberFormat('pt-BR', { maximumFractionDigits: 0 })

export const nota = (valor) => umaCasa.format(valor)
export const pessoas = (valor) => inteiro.format(valor)

/** Lista de anos por extenso: "2022 e 2023". */
export const anos = (lista) => (lista.length > 1 ? `${lista.slice(0, -1).join(', ')} e ${lista.at(-1)}` : String(lista[0] ?? ''))

/** Percentil com uma casa, sem ",0" quando é redondo: 98,4% / 85%. */
export const percentual = (valor) =>
  `${new Intl.NumberFormat('pt-BR', { maximumFractionDigits: 1 }).format(valor)}%`

/** Diferença com sinal explícito: +42,0 / −12,5. */
export const diferenca = (valor) => `${valor >= 0 ? '+' : '−'}${umaCasa.format(Math.abs(valor))}`

/** Z-Score com sinal e uma casa: +1,4 / −0,6. */
export const zscore = (valor) => diferenca(Math.round(valor * 10) / 10 || 0)

/** O Z-Score em palavras, para quem não conhece o termo. */
export function leituraZ(z) {
  if (z >= 2) return 'muito acima da média'
  if (z >= 1) return 'bem acima da média'
  if (z >= 0.5) return 'acima da média'
  if (z > -0.5) return 'perto da média'
  if (z > -1) return 'abaixo da média'
  return 'bem abaixo da média'
}

/** Aceita "680", "680,5" ou "680.5"; devolve null se não for número. */
export function lerNota(texto) {
  const limpo = String(texto).trim().replace(',', '.')
  if (limpo === '' || !/^\d+(\.\d+)?$/.test(limpo)) return null
  return Number(limpo)
}
