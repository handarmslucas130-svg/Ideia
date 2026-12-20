# Prompt para gerar um mapa novo — Coroa de Eldergard

## 1. Objetivo
Gerar um mapa novo válido, jogável e coerente, usando as regras existentes do gerador de mapa do projeto.
O mapa deve carregar sem erro, mostrar um chão temático, ter blockade e spawn seguro, e partir de valores já presentes no código.

## 2. Contexto do projeto
- Engine: Godot 4.4.1, GDScript.
- Mapa atual: um TileMapLayer de 64×44 tiles de 64px.
- Gerador interno: `World._generate_map()` em `scripts/game/world.gd`.
- Constantes de tile: `TILE := 64`, `MAP_W := 64`, `MAP_H := 44`.
- Tileset: `assets/tiles/tileset.png`, 4×2, índices 0..7.
- O gerador usa `_set_tile(tx, ty, idx)` e respeita `_water_cells`.
- A câmera limita o mundo com `world_px = Vector2(MAP_W*TILE, MAP_H*TILE)`.

## 3. O que o mapa deve ter
- Tamanho: 64×44 tiles, como o mapa base.
- Chão principal visível em toda a área jogável.
- Pelo menos uma região temática distinta, definida por predominância de tiles e posicionamento.
- Água ou praça ou bosque ou pátio, mas não.require todas as coisas ao mesmo tempo — escolher um foco.
- Bloco visual claro: jogador e inimigos não devem aparecer flutuando fora do chão.
- Espaço reservado para spawn seguro e para estruturas fixas, se o mapa for do tipo base.

## 4. Regras de tile
- Índices válidos: 0 a 7.
- Use os mesmos índices que o gerador atual quando o mapa for do tipo base.
- Use TilesetAtlasSource com `texture_region_size = Vector2i(TILE, TILE)`.
- Não invente novos tiles se a tarefa pedir apenas um mapa novo do sistema atual.
- Se pedirem um bioma novo, defina a lista de tiles usados e a lógica de escolha, antes de gerar.

## 5. Elementos obrigatórios de verificação
- Tiles definidos dentro dos limites 0..MAP_W-1 e 0..MAP_H-1.
-Água, se existir, registrada em `_water_cells` ou em estrutura equivalente.
- Pelo menos uma célula de chão livre para spawn do jogador.
- Não sobrepõe áreas reservadas se o mapa for integrado ao sistema de estruturas atual.
- O mapa deve ser determinístico ou ter seed documentada.

## 6. Entrada esperada do gerador
A pessoa que usa o prompt deve informar:
- nome do mapa
- foco temático
- tiles permitidos
- seed ou regra de aleatoriedade
- elementos obrigatórios (água, bosque, pátio, caminhos, strutures)
- posição de spawn sugerida

## 7. Saída esperada
- descrição do mapa em texto
- regras de geração em texto ou código, se for gerador procedural
- posição de spawn
- itens especiais se houver
- observações de integração com o sistema atual

## 8. Não fazer
- Não criar arquivos de tiles fora do projeto sem perguntar.
- Não mudar constantes globais sem aviso.
- Não gerar mapas que quebrem limite de tiles.
- Não assumir novos assets antes de confirmar.

## 9. Checklist de qualidade
- [ ] Tamanho 64×44
- [ ] Tiles válidos
- [ ] Chão visível
- [ ] Água/camada temática coerente
- [ ] Spawn seguro
- [ ] Sem sobreposição com estruturas fixas do sistema base
- [ ] Seed ou regra documentada
- [ ] Pode carregar no gerador atual ou tem plano de integracao

## 10. Observação final
Este prompt é uma receita de mapa novo, não uma fase pronta.
Ele descreve o que o mapa deve ter e como validar, antes de gerar ou integrar.
