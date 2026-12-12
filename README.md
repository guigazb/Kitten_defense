# Guia de Navegação e Arquitetura — Kitten Defense

Este documento serve como mapa oficial do repositório **Kitten Defense** (Godot 4.7) para orientar toda a equipe (programação, UI/UX, arte e áudio) sobre onde cada arquivo fica e como os sistemas conversam entre si.

---

## 1. Visão Geral da Estrutura de Pastas (`res://`)

```text
res://
├── assets/                  # Artes finais, spritesheets, ícones, fontes e áudios
├── dados/                   # Recursos (.tres) que configuram cada carta de planta
│   ├── carta_girassol.tres
│   ├── carta_babosa.tres
│   ├── carta_hortela.tres
│   ├── carta_flor_da_lua.tres
│   └── carta_caixa.tres
├── cenas/
│   ├── arena/               # Cenas das fases jogáveis
│   │   ├── fase_1_dia.tscn
│   │   ├── fase_2_noite.tscn
│   │   └── fase_3_final.tscn
│   ├── plantas/             # Molde base, variações de plantas e projétil
│   │   ├── planta_base.tscn
│   │   ├── girassol.tscn
│   │   ├── babosa.tscn
│   │   ├── hortela.tscn
│   │   ├── flor_da_lua.tscn
│   │   ├── caixa_papelao.tscn
│   │   └── projetil_nevoa.tscn
│   └── gatos/               # Molde base e variações de gatos
│       ├── gato_base.tscn
│       ├── gato_gordinho.tscn
│       └── gato_siames.tscn
├── scripts/                 # Lógica do jogo em GDScript (.gd)
│   ├── carta_planta.gd
│   ├── gerenciador_deck.gd
│   ├── arena_grid.gd
│   ├── planta_base.gd
│   ├── projetil_nevoa.gd
│   ├── gato_base.gd
│   ├── spawner_ondas.gd
│   └── hud_combate.gd
└── ui/                      # Interfaces, HUD e menus
    ├── hud_combate.tscn
    ├── menu_inicio.tscn
    ├── menu_fases.tscn
    └── menu_pause.tscn
```

> **Regra de ouro para a equipe:** Nunca ignore ou apague arquivos `.uid` nem `.import` ao subir alterações para o GitHub, pois a Godot 4.7 depende deles para manter os scripts conectados às cenas.

---

## 2. Como Cada Sistema Funciona

O núcleo do jogo combina um **tabuleiro em faixas** (*Plants vs. Zombies*) com um **deck rotativo de 4 cartas e barra de energia** (*Clash Royale*), usando um **medidor não-letal de distração/soneca** no lugar de dano.

```text
[GerenciadorDeck] ──(consome energia & rotaciona carta)──> [ArenaGrid]
       ▲                                                       │
 (gera energia)                                        (instancia planta)
       │                                                       ▼
  [PlantaBase] <──(mordisca / entra na caixa)── [GatoBase] <── [SpawnerOndas]
       │                                           ▲
 (dispara névoa) ──> [ProjetilNevoa] ──(distrai)───┘
```

### A. Sistema de Cartas e Deck Rotativo
* **Arquivos:** `scripts/carta_planta.gd`, `scripts/gerenciador_deck.gd` e pasta `dados/*.tres`.
* **Como funciona:**
  * Cada planta jogável possui um arquivo de recurso `.tres` (`CartaPlanta`) contendo seu `nome`, `custo` de energia, `icone` e a cena (`cena_planta`) que será instanciada.
  * O `GerenciadorDeck` precisa de **pelo menos 5 cartas** no array `baralho_completo`: 4 ficam na mão ativa (`mao_atual`) e o restante entra na `fila_compra`.
  * Quando o jogador planta uma carta, a energia é descontada, a carta usada vai para o fim da `fila_compra` e a próxima carta entra no espaço vazio da mão.
* **Modo Dia vs. Modo Noite:**
  * A variável exportada `fase_noturna` no `GerenciadorDeck` alterna a taxa de regeneração passiva de energia (`regeneracao_dia = 0.85/s` contra `regeneracao_noite = 0.15/s`), tornando essencial o uso de plantas produtoras baratas nas fases noturnas.

### B. Tabuleiro em Faixas (`ArenaGrid`)
* **Arquivos:** `scripts/arena_grid.gd` e cenas em `cenas/arena/`.
* **Como funciona:**
  * Gerencia uma grade lógica de `5 linhas x 9 colunas` com células de `96 x 96 px` (`864 x 480 px` no total).
  * Mantém o dicionário `celulas_ocupadas` (chave `Vector2i`) para impedir que duas plantas sejam colocadas no mesmo quadrado.
  * **Controles do tabuleiro:**
    * **Clique Esquerdo:** Planta a carta selecionada na célula clicada.
    * **Clique Direito (Regador):** Remove a planta da célula e devolve **50% do custo** em energia ao jogador.

### C. Plantas e Projéteis
* **Arquivos:** `scripts/planta_base.gd`, `scripts/projetil_nevoa.gd` e cenas em `cenas/plantas/`.
* **Como funciona:**
  * Todas as plantas derivam da cena molde `planta_base.tscn` (via **Cena Herdada**) e pertencem ao grupo `"plantas"`.
  * O comportamento muda conforme o `enum Tipo` escolhido no Inspetor:
    * `PRODUTORA` (*Girassol / Flor-da-Lua*): Adiciona energia ao `GerenciadorDeck` a cada `intervalo_acao` segundos.
    * `BLOQUEADORA` (*Babosa*): Possui alta `paciencia_max` para segurar o avanço dos gatos enquanto eles a mordiscam.
    * `BORRIFADORA` (*Hortelã*): Verifica se existe algum gato ativo na mesma `linha` à sua direita e dispara `projetil_nevoa.tscn` em linha reta.
    * `CAIXA` (*Caixa de Papelão*): Armadilha de uso único. O primeiro gato que encosta entra na caixa, fica imobilizado por `tempo_distracao_caixa` segundos e sai já com 40% de distração preenchida.

### D. Gatos e Combate Não-Letal
* **Arquivos:** `scripts/gato_base.gd` e cenas em `cenas/gatos/`.
* **Como funciona:**
  * Todos os gatos derivam de `gato_base.tscn` e pertencem ao grupo `"gatos"`.
  * Caminham da direita para a esquerda na sua `linha`. Ao colidir com uma `PlantaBase`, param para mordiscar (reduzindo a `paciencia_atual` da planta).
  * Quando atingidos por `ProjetilNevoa`, acumulam `distracao_atual`. Ao atingir `distracao_max`:
    * `satisfeito` torna-se `true`.
    * As colisões são desativadas (`monitoring = false`).
    * O gato vira de costas (`flip_h = true`) e caminha feliz de volta para fora da tela pela direita.
  * **Variações:**
    * **Gato Comum (`gato_base.tscn`):** Equilibrado em velocidade e distração.
    * **Gato Gordinho (`gato_gordinho.tscn`):** Maior `distracao_max` e menor `velocidade`.
    * **Gato Siamês (`gato_siames.tscn`):** Possui `pode_pular = true`, saltando uma célula (`96 px`) por cima da primeira planta que encontrar.

### E. Ondas de Gatos e Interface (HUD)
* **Arquivos:** `scripts/spawner_ondas.gd`, `scripts/hud_combate.gd` e `ui/hud_combate.tscn`.
* **Como funciona:**
  * O `SpawnerOndas` sorteia uma linha e instancia gatos da lista `cenas_gatos` até atingir `total_gatos_onda`. Quando todos os gatos saem satisfeitos, emite `fase_vencida`. Se algum gato ultrapassar a borda esquerda (`x < -30`), `ArenaGrid` dispara `vaso_alcancado` (derrota).
  * A `HUDCombate` (`CanvasLayer` com `Process Mode = Always`) escuta os sinais do deck, do spawner e da arena para atualizar a barra de energia, os 4 botões de cartas, o contador da onda e exibir o `PainelFim` (Vitória/Derrota) quando a partida termina.

---

## 3. Guia Rápido por Área da Equipe

### Para Programação (Configuração de Fases e Gameplay)
1. Ao criar novas variações de plantas ou gatos, sempre use **Cena → Nova Cena Herdada...** a partir de `planta_base.tscn` ou `gato_base.tscn`.
2. Mantenha o `Sprite2D` e o `CollisionShape2D` das entidades com **Position `(0, 0)`** para não desalinhar com o centro das células do `ArenaGrid`.
3. Para criar uma fase noturna, marque `Fase Noturna = true` no nó `GerenciadorDeck` e adicione um nó `CanvasModulate` na raiz da fase (ele escurece o cenário sem afetar a `HUDCombate`).

### Para Arte 2D (Dimensões e Encaixe)
* **Célula do Grid:** `96 x 96 px` (5 linhas x 9 colunas = `864 x 480 px`).
* **Sprites de Plantas e Gatos:** Devem caber visualmente dentro da altura de `96 px` (com pivô centralizado no meio da imagem) para não invadir a fileira vizinha.
* **Ícones das Cartas:** Exportar em `64 x 64 px` ou `128 x 128 px` e vincular no campo `Icone` dos arquivos `.tres` em `res://dados/`.
* **Fundos das Fases:** Desenhar respeitando o alinhamento da grade (iniciando na posição configurada do `ArenaGrid`, com área à esquerda reservada para os vasos protegidos).

### Para UI/UX e Áudio
* **Menus (`res://ui/`):** Manter `menu_inicio.tscn`, `menu_fases.tscn` e `menu_pause.tscn` isolados da lógica de combate, usando `get_tree().change_scene_to_file(...)` para navegar entre eles e as fases em `res://cenas/arena/`.
* **Áudio:** Adicionar nós `AudioStreamPlayer` nas cenas de fase (música de fundo Dia/Noite) e dentro de `planta_base.tscn`, `gato_base.tscn` e `hud_combate.tscn` para efeitos sonoros pontuais (borrifar, ronronar, clique de carta).