# Exemplo de mapa novo — Coroa de Eldergard

Este é um exemplo concreto do prompt de mapa novo, não uma fase pronta.
Ele mostra o que informar ao gerador e como ele seria gerado com o sistema actual.

## 1. Ficha do mapa

Nome: Pátio do Valeseco
Foco: pátio de chegada com lago pequeno e floreto de bosque.
Temática: chão de praça, água discreta, árvores periféricas, um caminho norte.
Tiles permitidos: 0 a 7, com os mesmos índices do gerador base.
Tile: 64px. Tamanho: 64×44.

## 2. O que o mapa deve ter

- Chão principal visível em toda a área jogável.
- Um foco claro: pátio central, não um mapa com tudo ao mesmo tempo.
- Água limitada, ou bosque limitado, ou pátio limpo — aqui é uma mistura pequena.
- Bloco visual claro: jogador e inimigos não aparecem flutuando fora do chão.
- Espaço reservado para spawn seguro e para o Ancião, o Mestre e o Castelo.

## 3. Sementes e regra de aleatoriedade

Seed: 20270109
Regra: usar a mesma semente oficial do gerador actual e documentá-la.

## 4. Posição de spawn sugerida

Spawn sugerido: tile 32,30, como no gerador base.
Motivo: a praça central já tem chão de pedra e caminho sul.

## 5. Como o gerador produz este exemplo

O gerador actual não aceita uma ficha externa.
Ele roda `World._generate_map()` no mundo atual.
Por isso este exemplo mostra a saída que a semente e as regras atuais dariam,
caso se reporçassem os geradores com o mesmo foco.

Passo a passo com o gerador actual:

- TileSet cria 8 tiles de 64px a partir de `assets/tiles/tileset.png`.
- Chão base: em cada célula, índice 1 ou 0 com probabilidade 0.16 para 1.
- Lago: círculo aproximado em torno do centro (12,23) com índice 3.
- Área de água regista cada célula em `_water_cells`.
- Bosque: árvores soltas no canto sudoeste, com índice 7, sem sobrepor água.
- Praia: células vizinhas ao lago com índice 6.
- Pátio do castelo: quadrante nordeste com índices 4 e 5.
- Caminhos de terra: traçados com índice 2 até ao Ancião, ao Mestre, ao Castelo e aos santuários.
- Praça central: piso de pedra com índice 4, borda e anel com índice 5.
- Estruturas fixas: posição das estruturas do hub, fonte, postes e bancos já definidas no código.
- Enemies: spawn aleatório fora do spawn, do castelo e da praça, com biome por distância.
- Boss: spawn fixo no pátio do castelo.

## 6. O que mudaria para este exemplo

Se o mapa fosse novo de verdade, a troca mínima seria:

- Nome: Pátio do Valeseco.
- Foco documentado: pátio com lago pequeno e floreto de bosque.
- Seed: 20270109.
- Lago mais pequeno e mais longe do pátio, se quiserem menos água.
- Bosque apenas num canto, não em dois.
- Não adicionar tiles novos, pois o prompt atual não pede isso.

## 7. Verificação que este exemplo cumpre

- [x] Tamanho 64×44
- [x] Tiles válidos 0..7
- [x] Chão visível em todo o lado jogável
- [x] Água registada em `_water_cells`
- [x] Celula de spawn livre: 32,30
- [x] Seed documentada: 20270109
- [x] Sem sobreposição com estruturas fixas do sistema base, pois usa as mesmas

## 8. Integración com o sistema actual

Este exemplo não cria ficheiros novos.
Ele descreve o mapa que o gerador actual já pode produzir,
caso se reporçassem as mesmas constantes com o foco escolhido.
Se o próximo passo for um mapa novo de verdade, a escolha é:

- Gerador procedural: definir parâmetros e sementes no `world.gd`.
- Fases hand-made: definir layouts fixos, como já fazem dungeon, torre e arena.

## 9. O que não fazer com este exemplo

- Não inventar tiles novos.
- Não mudar constantes globais sem aviso.
- Não assumir assets novos antes de confirmar.
- Não sobrepor as estruturas do hub ou as zonas reservadas do spawn e do castelo.
