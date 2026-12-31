# Datos de Pokémon Champions en un JSON propio, fuera de Core Data

Lo que puede usar un equipo de Pokémon Champions va en `champions.json`, separado de `pokedex.json`, y se lee directamente con `Codable` una sola vez y fuera del hilo principal. Matiza el [ADR 0001](0001-core-data-como-fuente-local-pokeapi-como-complemento.md), según el cual las pantallas leen siempre de Core Data: eso vale para la Pokédex. Los datos de Champions son de solo lectura, cambian enteros con cada reglamento y no guardan nada del usuario, así que importarlos solo añadiría migraciones y una espera al actualizar.

Pokémon Showdown es la fuente de lo permitido y de los valores propios de Champions; PokéAPI, la de los textos y las imágenes, porque no recoge esos cambios de los movimientos.

## Opciones consideradas

- **Entidades nuevas en Core Data**: descartada. Exige migrar el modelo y volver a importar con cada reglamento.
- **Ampliar `pokedex.json`**: descartada. Mezcla los valores de los juegos principales con los de Champions, que son distintos.

## Consecuencias

- Los equipos sí se guardarán en Core Data, solo con los identificadores de `champions.json`, que son los de Showdown y no cambian.
- Cada Pokémon enlaza con la Pokédex por su número nacional y, si es una forma regional, por el identificador de su forma.
- Un reglamento nuevo se añade a la lista del archivo. Los datos solo llegan al publicar una versión de la aplicación.
- Los textos en español que no son oficiales figuran en `provisionalSpanish`, dentro del archivo.
