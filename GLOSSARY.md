# PokedexiOS

Aplicación para consultar Pokémon y marcar favoritos. Este glosario fija los nombres de las colecciones y de las situaciones en que pueden encontrarse.

## Colecciones

**Pokédex**:
La colección de todos los Pokémon que ofrece la aplicación.
_Evitar_: Catálogo, lista principal

**Favoritos**:
La colección de los Pokémon que el usuario ha marcado como favoritos.
_Evitar_: Guardados, lista de favoritos

**Capturas**:
La sección en la que se elige un juego y se marcan los Pokémon de su registro.
_Evitar_: Pokédexes, colección

**Importación**:
La incorporación a la Pokédex de los Pokémon incluidos con la aplicación y la renovación de los datos de los que ya estaban. No cambia cuáles son favoritos ni el registro de cada juego.
_Evitar_: Descarga, sincronización

## Datos de un Pokémon

**Categoría**:
La denominación breve que describe a un Pokémon, como «Pokémon Semilla» para Bulbasaur.
_Evitar_: Especie, tipo

**Región**:
El territorio en el que se dio a conocer un Pokémon, como Kanto o Hisui. No equivale a la generación.
_Evitar_: Generación

**Forma regional**:
La variante de un Pokémon propia de Alola, Galar, Hisui o Paldea, con sus tipos, estadísticas y habilidades, como Growlithe de Hisui. Pertenece a su Pokémon: no cuenta como otro en la Pokédex ni en Favoritos.
_Evitar_: Variante, forma alternativa

**Pokédex de un juego**:
La lista numerada de los Pokémon que incluye un juego, como los 202 de Esmeralda. Un juego puede tener varias, y un Pokémon tiene un número distinto en cada una.
_Evitar_: Pokédex regional

**Pokédex nacional**:
La lista de todos los Pokémon que existían cuando salió un juego, con su número nacional, como los 386 de Esmeralda. Solo la tienen algunos juegos, y comparte el registro con la Pokédex del juego.
_Evitar_: Pokédex completa

**Registro de un juego**:
Los Pokémon que el usuario ha marcado como capturados en un juego. Cada Pokémon cuenta una vez por juego, aunque aparezca en varias de sus Pokédex o en una forma regional.
_Evitar_: Colección, progreso

## Equipos

**Equipo**:
Hasta seis Pokémon elegidos por el usuario para combatir en Pokémon Champions, con un nombre, un formato y un reglamento. No repite número de Pokédex.
_Evitar_: Plantilla, alineación

**Miembro**:
Un Pokémon dentro de un equipo, con su habilidad, objeto, movimientos, naturaleza y puntos.
_Evitar_: Integrante, hueco

**Formato**:
La modalidad de combate de un equipo: Doble o Individual.
_Evitar_: Reglamento, modo

**Reglamento**:
Lo que se puede usar en los combates clasificatorios de Pokémon Champions entre dos fechas, como el M-D.
_Evitar_: Temporada, formato

**Forma**:
La variante de un Pokémon que cambia sus tipos, estadísticas, habilidades o movimientos y se elige por separado en un equipo, como Rotom Lavado. Las formas regionales son un caso.
_Evitar_: Variante, versión

**Forma cosmética**:
La variante de un Pokémon que solo cambia su aspecto, como los motivos de Vivillon. No se elige por separado en un equipo.
_Evitar_: Forma

**Megaevolución**:
La transformación de un Pokémon durante el combate, con sus propios tipos, estadísticas y habilidad. Un Pokémon puede tener varias.
_Evitar_: Forma, evolución

**Megapiedra**:
El objeto que debe llevar un Pokémon para megaevolucionar. Decide cuál de sus megaevoluciones adopta.
_Evitar_: Piedra evolutiva

## Estados de una colección

**Carga**:
Situación en la que todavía no se sabe qué contiene una colección. Una colección con Pokémon ya disponibles no está en carga, aunque haya una importación en curso.
_Evitar_: Vacía, actualización

**Colección vacía**:
Colección cuyo contenido se conoce y no incluye ningún Pokémon, haya o no una búsqueda activa.
_Evitar_: Sin resultados

**Sin resultados**:
Situación en la que una colección tiene Pokémon, pero ninguno coincide con la búsqueda o con los filtros de región y de juego.
_Evitar_: Vacía, no disponible

**Fallo de carga**:
Situación en la que no se ha podido conocer el contenido de una colección y no hay Pokémon que mostrar.
_Evitar_: Vacía, no disponible
