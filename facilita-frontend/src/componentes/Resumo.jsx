import { Card, Flex, SimpleGrid, Stat } from '@chakra-ui/react'
import GroupsOutlined from '@mui/icons-material/GroupsOutlined'
import InsightsOutlined from '@mui/icons-material/InsightsOutlined'
import StraightenOutlined from '@mui/icons-material/StraightenOutlined'
import * as f from '../formato'
import Icone from './Icone'

function Indicador({ icone, rotulo, valor, unidade, detalhe, destaque = false }) {
  return (
    <Card.Root bg={destaque ? 'colorPalette.solid' : undefined} borderColor={destaque ? 'colorPalette.solid' : undefined}>
      <Card.Body>
        <Stat.Root>
          <Flex justify="space-between" gap="2">
            <Stat.Label color={destaque ? 'whiteAlpha.800' : 'fg.muted'}>{rotulo}</Stat.Label>
            <Icone de={icone} color={destaque ? 'whiteAlpha.800' : 'colorPalette.fg'} />
          </Flex>
          <Stat.ValueText mt="2" textStyle="4xl" fontWeight="bold" color={destaque ? 'white' : 'fg'} fontVariantNumeric="tabular-nums">
            {valor}
            {unidade && (
              <Stat.ValueUnit textStyle="md" color={destaque ? 'whiteAlpha.800' : 'fg.muted'}>
                {unidade}
              </Stat.ValueUnit>
            )}
          </Stat.ValueText>
          <Stat.HelpText mt="2" textStyle="sm" color={destaque ? 'whiteAlpha.900' : 'fg.muted'}>
            {detalhe}
          </Stat.HelpText>
        </Stat.Root>
      </Card.Body>
    </Card.Root>
  )
}

/**
 * Explica o Z-Score em pontos. A API não envia o desvio-padrão, mas ele sai de
 * diferença ÷ Z-Score; perto da média essa divisão fica imprecisa, então a frase
 * não cita a régua.
 */
function fraseZ(media) {
  const z = media.zscore
  const leitura = f.leituraZ(z)
  const Leitura = leitura[0].toUpperCase() + leitura.slice(1)
  if (Math.abs(z) < 0.3) return `${Leitura}: sua média está bem próxima da média dos participantes.`
  const regua = Math.round(Math.abs(media.diferenca / z) / 5) * 5
  const vezes = f.nota(Math.abs(z)).replace(',0', '')
  const quanto = Math.abs(z) >= 1 ? `${vezes} ${Math.abs(z) >= 2 ? 'vezes' : 'vez'} essa distância` : `${vezes} dessa distância`
  return `${Leitura}. As médias costumam variar cerca de ${regua} pontos em torno da média geral, e a sua está ${quanto} ${z > 0 ? 'acima' : 'abaixo'} dela.`
}

export default function Resumo({ resultado }) {
  const { media_geral: media } = resultado
  const abaixo = Math.round(media.percentil)
  return (
    <SimpleGrid columns={{ base: 1, sm: 3 }} gap="4">
      <Indicador
        destaque
        icone={InsightsOutlined}
        rotulo="Sua média geral"
        valor={f.nota(media.nota)}
        unidade="pts"
        detalhe={`${f.diferenca(media.diferenca)} pts em relação à média dos participantes (${f.nota(media.media_participantes)})`}
      />
      <Indicador
        icone={GroupsOutlined}
        rotulo="Percentil da média geral"
        valor={`${abaixo}%`}
        detalhe={`${abaixo} em cada 100 participantes tiveram média menor que a sua`}
      />
      <Indicador
        icone={StraightenOutlined}
        rotulo="Z-Score da média geral"
        valor={f.zscore(media.zscore)}
        detalhe={fraseZ(media)}
      />
    </SimpleGrid>
  )
}
