# CREDITS_AUDIO — LUME (Fase 4: áudio integrado 2026-12-30)

Licenças verificadas nos repositórios em 2026-12-30. Os 31 eventos (89 ficheiros) vivem em `audio/<categoria>/<ficheiro>.b64.txt` (base64 do WAV/OGG, padrão do projeto para push/CI e `include_filter="*.b64.txt"` no export Android; descodificados em runtime por `scripts/audio_lume.gd`). Fontes:

- **Robj1925/free-sfx-library** — catálogo CC0/Unlicense; usadas só subpastas `plinkfx` (LICENSE-SOUNDS.txt: CC0 1.0), `lavender-cc0-sounds` (CC0, packs Kenney) e `sfx-kit` (CC0).
- **geegaz/AudioEventSystem** — MIT (LICENCE.md no addon copiado).
- **yaotao3000/cozy-rpg-ui-sfx-free-50** — repositório retornou **404**; NÃO usado.
- Síntese própria (grilos/eco dos loops; vozes do corvo e do cervo em `tools/gerar_sons_animais.py`, sem samples) dedicada a CC0 pelo projeto.
- Repositórios AGPL ou sem licença arquivo a arquivo: ignorados.

| Arquivo | Origem no repo | Licença | Fonte |
|---|---|---|---|
| mineracao_pedra_1.wav | `sounds/plinkfx/farm/pickaxe-mine-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| mineracao_pedra_2.wav | `sounds/plinkfx/farm/pickaxe-mine-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| mineracao_pedra_3.wav | `sounds/plinkfx/farm/pickaxe-mine-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| mineracao_metal_1.wav | `sounds/lavender-cc0-sounds/100-CC0-wood-metal-SFX/hammer_01.ogg` | CC0 1.0 | lavender-cc0-sounds (Kenney/packs CC0) via Robj1925/free-sfx-library |
| mineracao_metal_2.wav | `sounds/lavender-cc0-sounds/100-CC0-wood-metal-SFX/hammer_02.ogg` | CC0 1.0 | lavender-cc0-sounds (Kenney/packs CC0) via Robj1925/free-sfx-library |
| mineracao_metal_3.wav | `sounds/lavender-cc0-sounds/100-CC0-wood-metal-SFX/hammer_03.ogg` | CC0 1.0 | lavender-cc0-sounds (Kenney/packs CC0) via Robj1925/free-sfx-library |
| cristal_ambar_quebra_1.wav | `sounds/plinkfx/world/glass-break-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| cristal_ambar_quebra_2.wav | `sounds/plinkfx/world/glass-break-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| cristal_ambar_quebra_3.wav | `sounds/plinkfx/world/glass-break-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| coleta_pickup_1.wav | `sounds/plinkfx/pickup/gem-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| coleta_pickup_2.wav | `sounds/plinkfx/pickup/gem-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| coleta_pickup_3.wav | `sounds/plinkfx/pickup/gem-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| espada_ar_1.wav | `sounds/plinkfx/world/swing-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| espada_ar_2.wav | `sounds/plinkfx/world/swing-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| espada_ar_3.wav | `sounds/plinkfx/world/swing-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| espada_alvo_1.wav | `sounds/plinkfx/hit/sword-clash-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| espada_alvo_2.wav | `sounds/plinkfx/hit/sword-clash-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| espada_alvo_3.wav | `sounds/plinkfx/hit/sword-clash-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| machado_ar_1.wav | `sounds/sfx-kit/whooshes/whoosh-fast-hard.wav` | CC0 1.0 | sfx-kit (Wyzowl) via Robj1925/free-sfx-library |
| machado_ar_2.wav | `sounds/sfx-kit/whooshes/whoosh-fast-medium.wav` | CC0 1.0 | sfx-kit (Wyzowl) via Robj1925/free-sfx-library |
| machado_ar_3.wav | `sounds/sfx-kit/whooshes/whoosh-fast-soft.wav` | CC0 1.0 | sfx-kit (Wyzowl) via Robj1925/free-sfx-library |
| machado_alvo_1.wav | `sounds/plinkfx/farm/axe-chop-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| machado_alvo_2.wav | `sounds/plinkfx/farm/axe-chop-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| machado_alvo_3.wav | `sounds/plinkfx/farm/axe-chop-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| passos_terra_1.wav | `sounds/plinkfx/footstep/step-sand-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| passos_terra_2.wav | `sounds/plinkfx/footstep/step-sand-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| passos_terra_3.wav | `sounds/plinkfx/footstep/step-sand-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| passos_grama_1.wav | `sounds/plinkfx/footstep/step-grass-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| passos_grama_2.wav | `sounds/plinkfx/footstep/step-grass-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| passos_grama_3.wav | `sounds/plinkfx/footstep/step-grass-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| passos_pedra_1.wav | `sounds/plinkfx/footstep/step-stone-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| passos_pedra_2.wav | `sounds/plinkfx/footstep/step-stone-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| passos_pedra_3.wav | `sounds/plinkfx/footstep/step-stone-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| lobo_dano_1.wav | `sounds/plinkfx/creature/creature-hurt-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| lobo_dano_2.wav | `sounds/plinkfx/creature/creature-hurt-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| lobo_dano_3.wav | `sounds/plinkfx/creature/creature-hurt-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| lobo_derrota_1.wav | `sounds/plinkfx/creature/creature-die-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| lobo_derrota_2.wav | `sounds/plinkfx/creature/creature-die-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| lobo_derrota_3.wav | `sounds/plinkfx/creature/creature-die-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| boss_dano_1.wav | `sounds/plinkfx/creature/growl-small-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| boss_dano_2.wav | `sounds/plinkfx/creature/growl-small-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| boss_dano_3.wav | `sounds/plinkfx/creature/growl-small-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| boss_derrota_1.wav | `sounds/plinkfx/creature/roar-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| boss_derrota_2.wav | `sounds/plinkfx/creature/roar-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| boss_derrota_3.wav | `sounds/plinkfx/creature/roar-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| bloco_madeira_1.wav | `sounds/lavender-cc0-sounds/100-CC0-wood-metal-SFX/wood_hit_01.ogg` | CC0 1.0 | lavender-cc0-sounds (Kenney/packs CC0) via Robj1925/free-sfx-library |
| bloco_madeira_2.wav | `sounds/lavender-cc0-sounds/100-CC0-wood-metal-SFX/wood_hit_02.ogg` | CC0 1.0 | lavender-cc0-sounds (Kenney/packs CC0) via Robj1925/free-sfx-library |
| bloco_madeira_3.wav | `sounds/lavender-cc0-sounds/100-CC0-wood-metal-SFX/wood_hit_03.ogg` | CC0 1.0 | lavender-cc0-sounds (Kenney/packs CC0) via Robj1925/free-sfx-library |
| bloco_pedra_1.wav | `sounds/plinkfx/world/thud-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| bloco_pedra_2.wav | `sounds/plinkfx/world/thud-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| bloco_pedra_3.wav | `sounds/plinkfx/world/thud-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| porta_abrir_1.wav | `sounds/plinkfx/mechanic/door-open-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| porta_abrir_2.wav | `sounds/plinkfx/mechanic/door-open-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| porta_abrir_3.wav | `sounds/plinkfx/mechanic/door-open-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| porteira_1.wav | `sounds/lavender-cc0-sounds/kenney_rpgaudio/Audio/creak1.ogg` | CC0 1.0 | lavender-cc0-sounds (Kenney/packs CC0) via Robj1925/free-sfx-library |
| porteira_2.wav | `sounds/lavender-cc0-sounds/kenney_rpgaudio/Audio/creak2.ogg` | CC0 1.0 | lavender-cc0-sounds (Kenney/packs CC0) via Robj1925/free-sfx-library |
| porteira_3.wav | `sounds/lavender-cc0-sounds/kenney_rpgaudio/Audio/creak3.ogg` | CC0 1.0 | lavender-cc0-sounds (Kenney/packs CC0) via Robj1925/free-sfx-library |
| colheita_1.wav | `sounds/plinkfx/farm/harvest-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| colheita_2.wav | `sounds/plinkfx/farm/harvest-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| colheita_3.wav | `sounds/plinkfx/farm/harvest-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| agua_regador_1.wav | `sounds/plinkfx/farm/watering-can-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| agua_regador_2.wav | `sounds/plinkfx/farm/watering-can-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| agua_regador_3.wav | `sounds/plinkfx/farm/watering-can-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| ui_clique_1.wav | `sounds/plinkfx/ui/click-soft-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| ui_clique_2.wav | `sounds/plinkfx/ui/click-soft-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| ui_clique_3.wav | `sounds/plinkfx/ui/click-soft-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| ui_confirmacao_1.wav | `sounds/plinkfx/ui/confirm-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| ui_confirmacao_2.wav | `sounds/plinkfx/ui/confirm-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| ui_confirmacao_3.wav | `sounds/plinkfx/ui/confirm-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| inventario_abrir_1.wav | `sounds/plinkfx/mechanic/chest-open-1.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| inventario_abrir_2.wav | `sounds/plinkfx/mechanic/chest-open-2.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| inventario_abrir_3.wav | `sounds/plinkfx/mechanic/chest-open-3.wav` | CC0 1.0 | plinkfx (Maximilian Feix) via Robj1925/free-sfx-library |
| corvo_pouso_1.wav | síntese própria (`tools/gerar_sons_animais.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| corvo_pouso_2.wav | síntese própria (`tools/gerar_sons_animais.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| corvo_pouso_3.wav | síntese própria (`tools/gerar_sons_animais.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| corvo_alimentado_1.wav | síntese própria (`tools/gerar_sons_animais.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| corvo_alimentado_2.wav | síntese própria (`tools/gerar_sons_animais.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| corvo_alimentado_3.wav | síntese própria (`tools/gerar_sons_animais.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| corvo_alerta_1.wav | síntese própria (`tools/gerar_sons_animais.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| corvo_alerta_2.wav | síntese própria (`tools/gerar_sons_animais.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| corvo_alerta_3.wav | síntese própria (`tools/gerar_sons_animais.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| cervo_alerta_1.wav | síntese própria (`tools/gerar_sons_animais.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| cervo_alerta_2.wav | síntese própria (`tools/gerar_sons_animais.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| cervo_alerta_3.wav | síntese própria (`tools/gerar_sons_animais.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| cervo_fuga_1.wav | síntese própria (`tools/gerar_sons_animais.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| cervo_fuga_2.wav | síntese própria (`tools/gerar_sons_animais.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| cervo_fuga_3.wav | síntese própria (`tools/gerar_sons_animais.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| ovelha_balido_1.wav | síntese própria (asset ovelha, `gerar_balido.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| ovelha_balido_2.wav | síntese própria (asset ovelha, `gerar_balido.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| ovelha_balido_3.wav | síntese própria (asset ovelha, `gerar_balido.py`), sem samples | CC0 1.0 declarada | projeto LUME |
| loop_floresta_noturna.ogg | `sounds/plinkfx/nature/wind-loop-1.wav` | CC0 1.0 + síntese própria CC0 | vento plinkfx em crossfade + grilos sintetizados próprios (CC0) |
| loop_mina_eco.ogg | `sounds/plinkfx/nature/wind-loop-2.wav + sounds/sfx-kit/everyday-props/props-drip.wav` | CC0 1.0 + processamento próprio | vento plinkfx filtrado + gotejamento sfx-kit CC0 + eco próprio |

- **AudioEventSystem** copiado para `addons/audio_event_system/` (scripts/icons/LICENCE/plugin, sem demo); única adaptação: tamanhos dos pools do AudioEventManager reduzidos para Mobile (24/4/4).
