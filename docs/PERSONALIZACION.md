# Personalización del personaje, aldeanos distintos y tienda de ropa

## Cómo se juega
- **Partida nueva:** al empezar aparece "Crea tu personaje" (piel, ojos, peinado, color de pelo, barba, ropa y accesorios).
- **Armario:** tecla **C**, o *Pausa > Personalizar personaje*, en cualquier momento.
- **Atuendos iniciales (gratis):** overol azul, verde y rojo, y sombrero de paja.
- **Tienda General:** entra y habla con **Dalia** (**E**). Ahí se compran el resto de overoles, moños,
  gorros, sombreros, parche pirata y orejas de elfo. Te pruebas la prenda antes de pagar.
  Las prendas bloqueadas en el armario dicen "Tienda".
- El aspecto y las prendas compradas se guardan con la partida (`appearance`). Las partidas antiguas
  cargan con el aspecto inicial.

## Aldeanos
Cada `data/npcs/*.tres` tiene ahora un recurso `look` (CharacterLook) editable en el Inspector.
Si un perfil no tiene `look`, usa el sprite base tintado como antes.

## Código
| Archivo | Qué hace |
|---|---|
| `scripts/actors/character_look.gd` | Datos del aspecto (recurso, se guarda en JSON) |
| `scripts/actors/character_catalog.gd` | Opciones, prendas y precios (`ITEMS`) y compositor de sprites con caché |
| `scripts/systems/wardrobe.gd` | Aspecto del jugador, prendas poseídas, comprar/equipar |
| `scripts/ui/customize_menu.gd` | Creación de personaje y armario |
| `scripts/ui/shop_menu.gd` | Tienda con vista previa |
| `scripts/ui/character_preview.gd` | Personaje en grande, con giro |
| `scripts/world/interior_db.gd` / `interior_room.gd` | La clave `shopkeeper` coloca a un tendero en una casa |

## Añadir cosas
- **Prenda nueva:** copia su capa a `asset_pack/Character/Layers/{idle,walk}/<id>.png` y añade `<id>` a
  `CharacterCatalog.ITEMS` (`price: 0` = inicial; mayor que 0 = se vende en la tienda).
- **Otro tendero:** crea su `NpcProfile` con `look` y añade `"shopkeeper"` al layout de una casa.
- **Regenerar capas** desde el pack original: `python3 tools/character/preparar_capas.py "<ruta>/Character/Character/PNG"`.

Nota: la primera vez que abras el proyecto, Godot importará los PNG nuevos de `Layers/` (crea sus `.import`).
