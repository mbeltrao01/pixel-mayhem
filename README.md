# Pixel Mayhem: A Última Resistência

Jogo de ação e plataforma em pixel art, feito em **Godot 4.8** (GDScript).
Resolução interna 960×540 (a mesma do jogo original em HTML, com as mesmas medidas de fase e física), escalada sem borrar. Exporta para web (single-threaded) e é publicado no GitHub Pages.

Controles: A/D ou setas mover, Espaço pular (segurar pula mais alto), W ou ↑ mirar para cima (com A/D, diagonal), S ou ↓ abaixar e, correndo, deslizar; S + Espaço desce de plataforma; J ou clique atirar; Q trocar arma; Esc pausa; F tela cheia.

## Como jogar

| Ação | Teclado | Controle |
|---|---|---|
| Andar | Setas ou A/D | Direcional ou analógico |
| Agachar | Seta para baixo ou S | Baixo |
| Pular | Espaço, K ou Z | A |
| Descer da plataforma | Baixo + pular | Baixo + A |
| Atirar | J, X ou Ctrl | X |
| Trocar arma | Q ou E | Y |
| Pausar | Esc ou P | Start |

## Rodar no computador

1. Instale o [Godot 4.8](https://godotengine.org/download) (versão padrão, não a .NET).
2. Abra o Godot, clique em **Importar** e escolha o `project.godot` desta pasta.
3. Aperte **F5**.

## Estrutura

```
assets/        sprites (tiras de quadros + animacoes.json), cenário, itens, HUD, sons e fonte
scenes/        title.tscn (escolha Max/Val) e level_1.tscn (Mundo 1: Floresta Perdida)
scripts/       jogador, inimigos, projéteis, efeitos, caixotes/barris, itens, câmera, HUD
tests/         teste automático que joga a fase e salva capturas de tela
legacy/        a versão antiga em HTML (também guardada no branch v0-html)
```

As animações são carregadas de `assets/sprites/animacoes.json`: cada entrada diz o arquivo, o tamanho do quadro,
o fps, se repete e o `anchor_x` (onde fica a cabeça), para o corpo não pular quando a animação troca.

## Teste automático

```
godot --rendering-driver opengl3 res://tests/autoplay.tscn -- --shots=/tmp/capturas
```

O teste segura "direita" e "atirar", pula os buracos e termina quando a fase é concluída.

## Publicação

O workflow `.github/workflows/pages.yml` exporta o jogo para web em todo push na `main` e publica no GitHub Pages.
Em **Settings → Pages**, a fonte precisa estar em **GitHub Actions**. A versão antiga continua acessível em `/legacy/`.

## Créditos

- Fonte Press Start 2P (SIL Open Font License), veja `assets/fonts/LICENSE.txt`.
- Sons sintetizados para o projeto.
