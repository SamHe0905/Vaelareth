# Vaelareth: Vestigio do Terceiro Despertar — Vertical Slice (Prologo + Ato I)

Este documento registra tudo o que foi entregue para transformar **Vigilia do Norte (Prologo)** e **Geada Rubra (Ato I)** em um **Vertical Slice jogavel e polido de 20 a 30 minutos** no Godot 4.7.2, o que ficou preservado mas oculto fora da demo e os proximos passos para a producao da campanha completa.

---

## 1. O que foi feito (Fases 1 a 6)

### Fase 1 — Correcoes Criticas de Combate (`player.gd` e `health_component.gd`)
- **Modificador de dano pre-HP (`HealthComponent.damage_modifier`):** reducao de dano (`Egide da Aurora`, `combo_guard_pct`) e aumento de dano recebido (`dmg_taken_pct`, como *Pacto Abissal*) agora sao calculados **antes** da subtracao de HP e antes da emissao de `damaged`.
  - Resultado: a Egide evita golpes fatais corretamente, multiplicadores de dano extra matam quando devem (sem ficar travados em 1 HP) e o numero flutuante de dano exibe o valor final real.
- **Calculo puro de dano e consumo real de *Lamina Encantada*:** `Player.get_attack_damage(step, include_enchant)` deixou de consumir `_enchanted_blade_timer` como efeito colateral. `compute_skill_damage()` e `_fire_astral_bolt()` consultam o dano puro sem gastar o buff, que agora so e consumido em `_on_hitbox_confirmed` quando um golpe realmente acerta um alvo.
- **Testes automatizados:** 3 novos casos em `tests/slice_tests.gd` (`SliceTests.run_phase1`).

### Fase 2 — Animacao Real em 4 Direcoes do Kaelen e Higiene de Assets
- **Spritesheets originais multi-quadro (`tools/build_kaelen_spritesheets.py`):** gerados 3 spritesheets `1104x192` (celulas `48x48`, 23 colunas x 4 direcoes `down / up / right / left`) para os 3 estilos (**Espadachim**, **Guerreiro** e **Arcanista**), contendo quadros reais de:
  - `idle` (3 quadros), `walk` (4 quadros), `attack1` (3), `attack2` (3), `attack3` (3), `dash` (2), `hurt` (2) e `dead` (3).
- **`AnimatedSprite2D` controlado pela StateMachine (`src/entities/player/player_sprite_frames.gd`):** substituido o antigo `Sprite2D` estatico (`hframes = 1`) por `AnimatedSprite2D` acionado pelos 6 estados da FSM (`Idle`, `Move`, `Attack`, `Dash`, `Hurt`, `Dead`), mantendo squash/stretch apenas como tempero visual e sincronizando os fantasmas de Dash com o `AtlasTexture` do quadro exato.
- **Arte e codigo 100% originais:** removidas todas as mencoes residuais a titulos de terceiros em `src/`, `tests/` e `tools/`.
- **Testes automatizados:** 2 casos em `SliceTests.run_phase2` validando os 3 `SpriteFrames` e as transicoes de animacao por estado/direcao.

### Fase 3 — Mapas Jogaveis de Verdade (Prologo e Ato I)
- **Prologo (`Vigilia do Norte`) reconstruido com `TileMapLayer` 16x16 (`1152x768`):**
  - Tileset original `src/assets/sprites/north_tileset_16.png` gerado por `tools/build_north_tileset.py`.
  - Construtor `src/world/prologue/vigilia_tilemap_builder.gd` criando 3 camadas reais (`GroundLayer`, `WallsLayer` com camada de fisica nativa no `TileSet`, e `DecorLayer`) com Posto da Torre, Patio de Treino Leste, Ponte das Brumas sobre fenda glacial e Cratera do Reator Norte, com camera acompanhando o jogador e minimapa dinamico.
- **Ato I (`Geada Rubra`) com colisoes poligonais fieis e escala coerente:**
  - Substituidos os retangulos genericos por 12 `CollisionPolygon2D` desenhados sobre o contorno de cada casa, penhasco, lago congelado, bosque e portico da mina em `src/world/geada_rubra_level.gd`.
  - Escala do jogador ajustada (`0.86`) para manter proporcao coerente com portas e construcoes.
- **Testes automatizados:** 2 casos em `SliceTests.run_phase3`.

### Fase 4 — 4 Inimigos Distintos do Ato I com FSM Propria e Telegraphs
Todos os encontros do Prologo e de Geada Rubra deixaram de usar variantes de `FrostWraith` e passaram a usar 4 inimigos distintos sobre `Act1EnemyBase` (`src/entities/enemies/act1/`), com sprites originais (`tools/build_act1_enemies_art.py`), maquinas de estados independentes e telegraphs legiveis:
1. **`GlacialStalker` (Corpo a corpo veloz):** `Patrol -> Rush` (aproximacao com desvio lateral) `-> Slash` (seta vermelha telegrafada 0,34s -> bote com hitbox -> recuperacao); sofre Stagger no Parry.
2. **`RimeArcher` (Atirador evasivo):** `Watch -> Kite` (mantem faixa media) `-> Retreat` (foge ativamente se o jogador chegar a < 88 px) `-> AimShoot` (linha ciano telegrafada 0,48s -> `FrostBolt` refletivel via Parry).
3. **`FrostGolem` (Tanque lento AoE com janela de punicao):** `Guard -> March -> Slam` (circulo vermelho crescente de 48 px em 0,65s -> onda de choque) `-> PunishWindow` (1,25s em estado `EXPOSTO!`, recebendo **+40% de dano**).
4. **`RuneChanter` (Suporte tatico):** `Orbit -> ChantBuff` (anel violeta-dourado 0,56s -> cura e aplica buff de velocidade/dano em aliados proximos) `-> Flee` (recua sob pressao).
- **Encontros pensados por fase:**
  - *Prologo:* Espreitador no Patio Leste (treino) -> Espreitador + Arqueiro na Ponte Norte -> Trio tatico (Golem + Arqueiro + Cantora) na Cratera Norte.
  - *Geada Rubra:* Espreitador + Arqueiro na passagem nevada -> Flanco Oeste (Golem + Cantora) -> Flanco Leste (Espreitador + Arqueiro), vinculados a missao do Capataz Doran (`q02`).
- **Testes automatizados:** 4 casos em `SliceTests.run_phase4` validando o comportamento de cada inimigo.

### Fase 5 — Chefe Kravok-Veyr Polido (`kravok_veyr.gd` e `glacial_strike.gd`)
- **Hitbox justa (zero dano de contato passivo):** a hitbox do dragao fica desativada durante o voo e windups, ativando-se apenas no bote real (`SWOOP_DIVE`).
- **Ciclo legivel com sinais visuais e sonoros:**
  - `SWOOP_WINDUP` (seta carmesim + rugido agudo) -> `SWOOP_DIVE` (bote aparavel) -> `PUNISH_LANDED` (pouso baixo `EXPOSTO!` por 1,30s na Fase 1 / 1,05s na Fase 2 com **+30% de dano**).
  - `BREATH_WINDUP` (telegraph ciano + acorde arcano) -> leque de projeteis refletiveis (`3` na Fase 1, `5` na Fase 2) -> `PUNISH_LANDED`.
  - Fase 2 (`<= 50% HP`): breve invulnerabilidade de transicao (`0,75s`) e `GlacialStrike` redesenhado com anel externo, preenchimento progressivo e alerta sonoro (`0,90s` antes da detonacao).
- **Barra de Postura (Poise / Stagger):** integrada ao HUD (`EventBus.boss_poise_changed` e `boss_staggered`). Golpes, skills, ataques carregados e especialmente Parry (+100 Poise) quebram a postura do chefe por `2,8s` com **+50% de dano recebido**.
- **Testes automatizados:** 2 casos em `SliceTests.run_phase5`.

### Fase 6 — Fluxo Fechado do Vertical Slice e Tela de Fim da Demo
- **Flag centralizada `GameManager.VERTICAL_SLICE_MODE = true`** (sem apagar nenhum codigo da campanha completa):
  - **Fluxo completo:** `Menu Principal -> Prologo (Vigilia do Norte) -> Ato I (Geada Rubra) -> Chefe Kravok-Veyr -> Dialogo final com Sabio Aldric -> DemoEndScreen`.
  - **`DemoEndScreen` (`src/ui/demo_end_screen.tscn/.gd`):** exibe tempo de jogo formatado (`MM:SS` / `HH:MM:SS`), nivel, estilo, pontuacao, nivel de forja, status do chefe, convite para a campanha completa e botoes acessiveis (*Jogar Novamente* e *Menu Principal*).
  - **Restricao limpa no Menu e Mapa-Mundi:** ocultados o botao *Arena Boss Rush*, a porta da masmorra secundaria *Cripta Glacial*, a cacada pos-Ato I (*Vorag*) e os pinos dos Atos II a V no `WorldMapOverlay` enquanto `VERTICAL_SLICE_MODE` estiver ativo.
- **Testes automatizados:** 2 casos em `SliceTests.run_phase6`. Total da suite: **72/72 checks verdes**.

---

## 2. O que ficou de fora (preservado para a campanha completa)
Nenhum arquivo dos Atos II a V foi removido; eles permanecem compilando no Parse-Gate e cobertos pela suite de testes, apenas ocultos da navegacao da demo via `GameManager.VERTICAL_SLICE_MODE`:
- **Atos II a V:** Dunas do Clamor, Selva do Lamento, Porto Brasa, Bastiao Quebrado, Canion das Nevoas, Forja de Ferro, Trono das Brumas, Limiar das Cinzas e Fenda do Vestigio (e seus respectivos chefes e epilogos ramificados).
- **Masmorras Secundarias e Puzzles Extras:** Cripta Glacial, Catacumbas de Areia, Gruta Bioluminescente, Fornalha Oculta e Altar da Eternidade.
- **Endgame / Extras:** Arena Boss Rush, Cacadas de Elite pos-ato e ciclo New Game+.

---

## 3. Proximos Passos Recomendados
1. **Playtest humano do slice completo (20–30 min):** calibrar curvas de HP/dano do Golem, Cantora e Kravok-Veyr com base em feedback real de jogadores em todos os 3 estilos (Espadachim, Guerreiro, Arcanista).
2. **Animacoes multi-quadro para os 4 inimigos e Kravok-Veyr:** aplicar o mesmo pipeline de `AnimatedSprite2D` da Fase 2 aos 4 inimigos do Ato I e adicionar animacao de pouso/asas ao Kravok-Veyr.
3. **TileMapLayer nativo para Geada Rubra e Atos II–V:** migrar o mapa pintado de Geada Rubra (e gradualmente as regioes seguintes ao desativar `VERTICAL_SLICE_MODE`) para tilesets 16x16 modulares com animacao de agua/neve e iluminacao dinamica.
4. **Mixagem de audio dedicada:** adicionar efeitos sonoros especificos para passos na neve, escudo de Golem, cantico da `RuneChanter` e transicao da Fase 2 do chefe.
5. **Reabertura progressiva da campanha:** quando cada Ato seguinte atingir o mesmo padrao de qualidade do Ato I (mapa jogavel, inimigos com FSM propria e chefe com telegraphs/Poise), basta liberar sua regiao ou alternar `VERTICAL_SLICE_MODE = false`.
