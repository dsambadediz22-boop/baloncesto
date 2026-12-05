# Gestión de un equipo de baloncesto

Práctica de **Tecnología en Actividad Física** (curso 26-27).

- **App:** un único archivo `index.html` (HTML + CSS + JavaScript), publicado con GitHub Pages.
- **Base de datos:** Supabase (PostgreSQL), 11 tablas: 8 de entidades y 3 de correspondencias N:M.
- **Script de la base de datos:** `schema.sql`.

## Puesta en marcha

1. **Supabase:** crear un proyecto. Después, en *SQL Editor*, pegar `schema.sql` y pulsar *Run*.
2. **Claves:** en *Project Settings → API keys*, copiar la *Project URL* y la clave **pública** (*anon* o *publishable*). Pegarlas al principio del `<script>` de `index.html`, en `SUPABASE_URL` y `SUPABASE_KEY`.
3. **GitHub:** crear un repositorio **público** y subir `index.html`, `schema.sql` y `README.md`.
4. **GitHub Pages:** en *Settings → Pages → Deploy from a branch*, elegir la rama `main` y la carpeta `/ (root)`. La app queda en `https://USUARIO.github.io/REPO/`.

> La clave pública puede estar en un repositorio público porque Supabase la protege con RLS. **Nunca** se sube la clave `service_role`. Todos los datos son inventados.

## Modelo de datos

| Tabla | Tipo | Claves |
|---|---|---|
| equipo | entidad | PK id_equipo |
| jugador | entidad | PK id_jugador, FK id_equipo |
| cuerpo_tecnico | entidad | PK id_cuerpotecnico, FK id_equipo |
| entrenamiento | entidad | PK id_entrenamiento, FK id_equipo |
| ejercicio | entidad | PK id_ejercicio |
| lesion | entidad | PK id_lesion, FK id_jugador |
| partido | entidad | PK id_partido |
| asistencia | N:M Jugador–Entrenamiento (como entidad) | PK id_asistencia, UNIQUE(id_jugador, id_entrenamiento) |
| incluye | N:M Entrenamiento–Ejercicio | PK (id_entrenamiento, id_ejercicio) |
| disputa | N:M Equipo–Partido | PK (id_equipo, id_partido) |
| estadistica ("Juegan") | N:M Jugador–Partido | PK (id_jugador, id_partido) |

**Atributos derivados.** No se guardan en la base de datos. Se calculan en el JavaScript, en la sección 4 de `index.html`, y en la app aparecen marcados con **ƒ**:

- estado del jugador
- edad
- puntos
- % de tiro
- duración total del entrenamiento
- ganador del partido

**Coherencia de los ciclos.** La controlan triggers definidos en `schema.sql`:

- `trg_asistencia`: un jugador solo puede tener asistencia en entrenamientos de su equipo.
- `trg_estadistica`: un jugador solo puede tener estadísticas en partidos de su equipo.
- `trg_disputa`: cada partido tiene como máximo 2 equipos, uno propio y uno rival.

## Estructura de index.html

1. Configuración de Supabase
2. Carga de datos
3. Utilidades
4. Atributos derivados
5. Definición de pantallas (`ENTIDADES`): para añadir un campo basta con añadir una línea en `campos`.
6. Componentes genéricos: tabla, formulario y borrado
7. Inicio
8. Detalle de entrenamiento: ejercicios y asistencia
9. Partidos y estadísticas
10. Navegación y arranque
