# Core Data como fuente local y PokéAPI como origen del JSON incluido

Las pantallas leen siempre de Core Data, que se rellena con el JSON incluido en la aplicación. PokéAPI se consulta solo durante el desarrollo, para regenerar ese JSON; la aplicación nunca la llama. Los datos apenas cambian entre juegos y una sola consulta GraphQL los devuelve completos, así que la Pokédex ofrece todos sus datos sin conexión desde el primer arranque y no necesita gestionar límites de uso, reintentos ni caducidad.

## Opciones consideradas

- **Aplicación completamente online**: descartada. El listado REST solo ofrece nombres y enlaces, por lo que mostrar datos completos exige varias peticiones por Pokémon. Además, Favoritos y la política de uso seguirían necesitando almacenamiento local.
- **La aplicación consulta PokéAPI y guarda los resultados en Core Data**: descartada. Fue el planteamiento inicial, pero añade a la aplicación una capa de red y sus fallos para obtener datos que ya pueden ir incluidos.
- **Mantener el JSON anterior sin PokéAPI**: descartada. Contiene 898 Pokémon, le faltan las estadísticas base de 89 y solo tiene descripciones en inglés.

## Consecuencias

- Los datos nuevos solo llegan al publicar una versión de la aplicación.
- Una importación actualiza los datos de los Pokémon existentes, pero nunca modifica cuáles son favoritos ni el registro de Pokémon capturados en cada juego.
- Las imágenes y los mapas siguen descargándose, por lo que necesitan conexión la primera vez.
