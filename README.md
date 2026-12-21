# Blackjack RPG

RPG 2D por turnos hecho en Godot: el daño de cada ataque depende de una mano de blackjack. Cerca de 21 pega más; si te pasas, fallas.

## Cómo abrirlo

1. Instala **Godot 4.8** (versión estándar, no .NET). En Windows: `winget install GodotEngine.GodotEngine`
2. Clona el repo:
   ```
   git clone https://github.com/andres3449/JOGO1_GDS_2D_BLACKJACK_RPG.git
   ```
3. En Godot: **Importar** → elige `project.godot` → **F5** para jugar.

Usen todos la misma versión de Godot: abrir el proyecto con otra puede modificar archivos.

## Dónde está cada cosa

| Para cambiar | Archivo |
|---|---|
| Personajes jugables y sus habilidades | `scripts/data/heroes.gd` |
| Consumibles: efecto, precio y color de su carta | `scripts/data/items.gd` (efecto en `battle.gd`, `_use_item`) |
| Tiendas: dónde están y cuándo aparecen | `scripts/data/world_map.gd` (`SHOPS`) |
| Reliquias (pasivas, toda la partida) | `scripts/data/relics.gd` |
| Cartas especiales del mazo (fuego, hielo, oro, rayo) y runas | `scripts/data/enchants.gd` y `items.gd` |
| Cofres, misiones de aldeanos, caminos que se ramifican | `scripts/data/world_map.gd` (`CHESTS`, `QUESTS`, `FOES` con `stage`) |
| Casino de la aldea | `scripts/ui/casino.gd` |
| Doblar la apuesta | `scripts/combat/battle.gd` (`double`) y `damage.gd` (`DOUBLE`) |
| Efectos de pantalla (temblor, destellos, cámara lenta) | `scripts/ui/battle_ui.gd` (`shake`, `flash`, `burst`) |
| Reglas propias de cada monstruo y monedas que deja | `scripts/data/enemies.gd` |
| Choque (x1.5 / x0.5) y cálculo del daño | `scripts/combat/damage.gd` |
| Quién ataca primero (el que gana el choque) | `scripts/combat/battle.gd` (`_round`) |
| Vidas (3 por partida) y Game Over | `scripts/game_state.gd` (`MAX_LIVES`) y `battle.gd` (`_run_game`) |
| Felicitaciones al ganar y créditos (nombres de los autores) | `scripts/ui/ending.gd` (`AUTHORS`, `RESOURCES`) |
| Pantalla de inicio (título del juego, menú, opciones) | `scripts/ui/title_screen.gd` |
| Instrucciones (diapositivas) | `scripts/ui/instructions.gd` (`SLIDES`) |
| Opciones guardadas: volumen, pantalla completa, velocidad | `scripts/settings.gd` |
| Pantalla para elegir personaje | `scripts/ui/select_screen.gd` |
| Dibujo de personajes, todos los monstruos, cofre, íconos y el ícono del juego (se generan con Godot) | `tools/hero_sprites.gd` |
| Mapa, personajes, diálogos y posición de enemigos | `scripts/data/world_map.gd` |
| Dibujo del terreno | `scripts/world/terrain.gd` |
| Caminar, entrar en combate | `scripts/world/` |
| Lo que pasa del mapa al combate | `scripts/game_state.gd` |
| Daño según la mano | `scripts/combat/damage.gd` |
| Enemigos, vida, fondos, música | `scripts/data/enemies.gd` |
| Costo de hechizos y lista de mejoras | `scripts/data/spells.gd` |
| Turnos, efecto de hechizos y mejoras | `scripts/combat/battle.gd` |
| Cartas y suma de la mano | `scripts/cards/` |
| Pantalla, botones, sonido | `scripts/ui/battle_ui.gd` |

## Trabajar a la par

1. `git pull` en `main` antes de empezar.
2. Una rama por tarea: `git switch -c mapa`
3. Commit, `git push -u origin mapa` y Pull Request en GitHub.

- Eviten editar a la vez la misma escena (`.tscn`): sus conflictos son difíciles de resolver.
- Suban también los archivos `.import` y `.uid`; Godot los necesita. La carpeta `.godot/` no se sube.

## Pruebas

Reglas y balance, y que el mapa se pueda terminar (`godot` es el ejecutable de Godot):

```
godot --headless --path . -s tests/test_rules.gd
godot --headless --path . -s tests/test_world.gd
```

## Recursos

Todos CC0, salvo el sprite del protagonista. Fuentes en [CREDITS.md](CREDITS.md).
