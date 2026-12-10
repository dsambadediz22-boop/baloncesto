-- =====================================================================
--  APP DE GESTIÓN DE UN EQUIPO DE BALONCESTO · Tecnología en AF 26-27
--  Script para Supabase: Dashboard > SQL Editor > New query > pegar > Run
--  ¡OJO! Borra y vuelve a crear las tablas (se pierden los datos).
-- =====================================================================

drop table if exists estadistica, disputa, partido, lesion, asistencia,
  incluye, ejercicio, entrenamiento, cuerpo_tecnico, jugador, equipo cascade;

-- ---------------------------------------------------------------------
-- 1. TABLAS DE ENTIDADES
-- ---------------------------------------------------------------------

-- Cada fila = un equipo en una temporada/categoría. Los rivales también son equipos.
create table equipo (
  id_equipo  bigint generated always as identity primary key,
  nombre     text not null,
  categoria  text,
  temporada  text,
  tipo       text not null default 'propio' check (tipo in ('propio', 'rival'))
);

-- Regla 4 (1:N, lado N obligatorio): la FK id_equipo va en jugador y es NOT NULL.
-- El "estado" (lesionado/disponible) NO se guarda: se calcula a partir de lesion.
create table jugador (
  id_jugador        bigint generated always as identity primary key,
  id_equipo         bigint not null references equipo(id_equipo) on delete restrict,
  nombre            text not null,
  dni               text,
  fecha_nacimiento  date,
  altura            int check (altura between 120 and 250),      -- cm
  peso              numeric(5,1) check (peso between 30 and 200), -- kg
  posicion          text check (posicion in ('Base','Escolta','Alero','Ala-pívot','Pívot')),
  dorsal            int check (dorsal between 0 and 99),
  unique (id_equipo, dorsal)            -- no puede haber dos dorsales iguales en un equipo
);

create table cuerpo_tecnico (
  id_cuerpotecnico  bigint generated always as identity primary key,
  id_equipo         bigint not null references equipo(id_equipo) on delete restrict,
  nombre            text not null,
  dni               text,
  cargo             text,
  telefono          text
);

-- duracion_total NO se guarda: se calcula sumando incluye.duracion
create table entrenamiento (
  id_entrenamiento  bigint generated always as identity primary key,
  id_equipo         bigint not null references equipo(id_equipo) on delete restrict,
  fecha             date not null,
  hora              time,
  objetivo          text,
  valoracion        text
);

-- Catálogo reutilizable de ejercicios
create table ejercicio (
  id_ejercicio  bigint generated always as identity primary key,
  nombre        text not null,
  descripcion   text,
  objetivo      text,
  intensidad    text check (intensidad in ('Baja','Media','Alta')),
  material      text,
  video_url     text            -- enlace al vídeo explicativo (opcional)
);

-- Fecha de alta PREVISTA obligatoria; fecha de alta REAL opcional
create table lesion (
  id_lesion            bigint generated always as identity primary key,
  id_jugador           bigint not null references jugador(id_jugador) on delete cascade,
  tipo                 text not null,
  zona                 text,
  fecha_inicio         date not null,
  fecha_alta_prevista  date not null,
  fecha_alta_real      date,
  gravedad             text check (gravedad in ('Leve','Moderada','Grave')),
  check (fecha_alta_prevista >= fecha_inicio),
  check (fecha_alta_real is null or fecha_alta_real >= fecha_inicio)
);

create table partido (
  id_partido   bigint generated always as identity primary key,
  fecha        date not null,
  competicion  text,
  jornada      int check (jornada > 0)
);

-- ---------------------------------------------------------------------
-- 2. TABLAS DE CORRESPONDENCIAS N:M (Regla 6)
--    Los atributos que dependen de las DOS entidades van aquí (2FN).
-- ---------------------------------------------------------------------

-- Entrenamiento N:M Ejercicio
create table incluye (
  id_entrenamiento  bigint references entrenamiento(id_entrenamiento) on delete cascade,
  id_ejercicio      bigint references ejercicio(id_ejercicio) on delete restrict,
  duracion          int not null check (duracion > 0),   -- minutos
  orden             int check (orden > 0),
  repeticiones      int check (repeticiones > 0),
  primary key (id_entrenamiento, id_ejercicio)
);

-- Jugador N:M Entrenamiento, resuelta como entidad (tiene atributos propios)
create table asistencia (
  id_asistencia     bigint generated always as identity primary key,
  id_jugador        bigint not null references jugador(id_jugador) on delete cascade,
  id_entrenamiento  bigint not null references entrenamiento(id_entrenamiento) on delete cascade,
  presente          boolean not null default true,
  justificada       boolean not null default false,
  retraso           int not null default 0 check (retraso >= 0),   -- minutos
  unique (id_jugador, id_entrenamiento)   -- un registro por jugador y entrenamiento
);

-- Equipo N:M Partido. Cada partido: 2 filas (propio + rival). Ganador = calculado.
create table disputa (
  id_equipo        bigint references equipo(id_equipo) on delete restrict,
  id_partido       bigint references partido(id_partido) on delete cascade,
  local_visitante  text not null check (local_visitante in ('local','visitante')),
  puntos           int check (puntos >= 0),    -- null = partido aún no jugado
  primary key (id_equipo, id_partido)
);

-- Correspondencia "Juegan": Jugador N:M Partido. Puntos y % se CALCULAN.
create table estadistica (
  id_jugador               bigint references jugador(id_jugador) on delete cascade,
  id_partido               bigint references partido(id_partido) on delete cascade,
  minutos                  int not null default 0 check (minutos between 0 and 60),
  rebotes                  int not null default 0 check (rebotes >= 0),
  pases_de_canasta         int not null default 0 check (pases_de_canasta >= 0),
  robos                    int not null default 0 check (robos >= 0),
  tapones                  int not null default 0 check (tapones >= 0),
  perdidas                 int not null default 0 check (perdidas >= 0),
  faltas                   int not null default 0 check (faltas between 0 and 5),
  tiros_libres_intentados  int not null default 0 check (tiros_libres_intentados >= 0),
  tiros_libres_anotados    int not null default 0 check (tiros_libres_anotados >= 0),
  tiros_de_2_intentados    int not null default 0 check (tiros_de_2_intentados >= 0),
  tiros_de_2_anotados      int not null default 0 check (tiros_de_2_anotados >= 0),
  tiros_de_3_intentados    int not null default 0 check (tiros_de_3_intentados >= 0),
  tiros_de_3_anotados      int not null default 0 check (tiros_de_3_anotados >= 0),
  primary key (id_jugador, id_partido),
  check (tiros_libres_anotados <= tiros_libres_intentados),
  check (tiros_de_2_anotados   <= tiros_de_2_intentados),
  check (tiros_de_3_anotados   <= tiros_de_3_intentados)
);

-- ---------------------------------------------------------------------
-- 3. TRIGGERS DE COHERENCIA (controlan los ciclos del modelo)
-- ---------------------------------------------------------------------

-- Un jugador solo puede tener asistencia en entrenamientos de SU equipo
create or replace function comprobar_asistencia() returns trigger
language plpgsql as $$
begin
  if (select id_equipo from jugador where id_jugador = new.id_jugador)
     is distinct from
     (select id_equipo from entrenamiento where id_entrenamiento = new.id_entrenamiento) then
    raise exception 'El jugador no pertenece al equipo de ese entrenamiento';
  end if;
  return new;
end $$;

create trigger trg_asistencia before insert or update on asistencia
for each row execute function comprobar_asistencia();

-- Un jugador solo puede tener estadísticas en partidos que dispute SU equipo
create or replace function comprobar_estadistica() returns trigger
language plpgsql as $$
begin
  if not exists (
    select 1 from disputa d join jugador j on j.id_equipo = d.id_equipo
    where d.id_partido = new.id_partido and j.id_jugador = new.id_jugador) then
    raise exception 'El equipo de ese jugador no disputa ese partido';
  end if;
  return new;
end $$;

create trigger trg_estadistica before insert or update on estadistica
for each row execute function comprobar_estadistica();

-- Un partido tiene como máximo 2 equipos, y no del mismo tipo (propio vs rival)
create or replace function comprobar_disputa() returns trigger
language plpgsql as $$
declare
  tipo_nuevo text;
begin
  select tipo into tipo_nuevo from equipo where id_equipo = new.id_equipo;

  if (select count(*) from disputa
      where id_partido = new.id_partido
        and id_equipo <> new.id_equipo
        and (tg_op = 'INSERT' or id_equipo <> old.id_equipo)) >= 2 then
    raise exception 'Un partido solo puede tener 2 equipos';
  end if;

  if exists (select 1 from disputa d join equipo e on e.id_equipo = d.id_equipo
             where d.id_partido = new.id_partido
               and d.id_equipo <> new.id_equipo
               and (tg_op = 'INSERT' or d.id_equipo <> old.id_equipo)
               and e.tipo = tipo_nuevo) then
    raise exception 'Un partido enfrenta a un equipo propio contra un rival';
  end if;
  return new;
end $$;

create trigger trg_disputa before insert or update on disputa
for each row execute function comprobar_disputa();

-- ---------------------------------------------------------------------
-- 4. PERMISOS (RLS). Acceso abierto con la clave pública: SOLO PARA LA
--    DEMO DE CLASE. Usad datos inventados (nada de DNI reales).
-- ---------------------------------------------------------------------
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on all tables in schema public to anon, authenticated;
grant usage, select on all sequences in schema public to anon, authenticated;

do $$
declare t text;
begin
  foreach t in array array['equipo','jugador','cuerpo_tecnico','entrenamiento','ejercicio',
                           'incluye','asistencia','lesion','partido','disputa','estadistica'] loop
    execute format('alter table %I enable row level security', t);
    execute format('create policy "acceso_demo" on %I for all to anon, authenticated using (true) with check (true)', t);
  end loop;
end $$;

-- ---------------------------------------------------------------------
-- 5. DATOS DE EJEMPLO (fechas relativas a hoy, así la demo siempre "cuadra")
-- ---------------------------------------------------------------------
insert into equipo (nombre, categoria, temporada, tipo) values
  ('CB Facultad',              'Senior masculino', '2026-27', 'propio'),  -- id 1
  ('CB Atlético Norte',        'Senior masculino', '2026-27', 'rival'),   -- id 2
  ('Baloncesto Ciudad Jardín', 'Senior masculino', '2026-27', 'rival'),   -- id 3
  ('CD Ribera',                'Senior masculino', '2026-27', 'rival');   -- id 4

insert into jugador (id_equipo, nombre, dni, fecha_nacimiento, altura, peso, posicion, dorsal) values
  (1, 'Álvaro Martín',   '00000001R', '2002-03-14', 182,  78, 'Base',       4),
  (1, 'Hugo Sánchez',    '00000002W', '2003-07-02', 190,  84, 'Escolta',    7),
  (1, 'Pablo Romero',    '00000003A', '2001-11-21', 196,  90, 'Alero',      9),
  (1, 'Daniel Ortega',   '00000004G', '2004-01-09', 194,  86, 'Alero',     11),
  (1, 'Javier Molina',   '00000005M', '2002-05-30', 201,  98, 'Ala-pívot', 13),
  (1, 'Sergio Navarro',  '00000006Y', '2000-09-17', 206, 105, 'Pívot',     15),
  (1, 'Marcos Gil',      '00000007F', '2005-02-11', 178,  72, 'Base',       5),
  (1, 'Adrián Castro',   '00000008P', '2003-12-05', 188,  80, 'Escolta',   21),
  (1, 'Iván Rubio',      '00000009D', '2004-08-19', 199,  95, 'Ala-pívot', 23),
  (1, 'Rubén Herrera',   '00000010X', '2001-04-27', 204, 102, 'Pívot',     33);

insert into cuerpo_tecnico (id_equipo, nombre, dni, cargo, telefono) values
  (1, 'Laura Vidal',  '00000011B', 'Entrenadora principal', '600 000 001'),
  (1, 'Carlos Prieto','00000012N', 'Segundo entrenador',    '600 000 002'),
  (1, 'Marta León',   '00000013J', 'Preparadora física',    '600 000 003');

insert into ejercicio (nombre, descripcion, objetivo, intensidad, material) values
  ('Calentamiento dinámico', 'Movilidad articular y desplazamientos progresivos', 'Activación', 'Baja', 'Conos'),
  ('Rueda de bandejas',      'Bandejas por ambos lados en dos filas',             'Finalización', 'Media', 'Balones'),
  ('Tiro en 5 posiciones',   'Series de tiro desde 5 puntos del perímetro',       'Tiro exterior', 'Media', 'Balones'),
  ('Defensa 1x1 en zigzag',  'Desplazamiento defensivo lateral por todo el campo','Defensa individual', 'Alta', 'Ninguno'),
  ('Contraataque 3x2',       'Superioridad en transición tras rebote',            'Transición', 'Alta', 'Balones, petos'),
  ('Partido 5x5 con reglas', 'Juego real con condicionantes del entrenador',      'Juego colectivo', 'Alta', 'Petos, balones');

insert into entrenamiento (id_equipo, fecha, hora, objetivo, valoracion) values
  (1, current_date - 6, '19:00', 'Tiro y finalización',  'Buena intensidad, mejorar % de tiro libre'),
  (1, current_date - 4, '19:00', 'Defensa y transición', 'Defensa intensa, falta comunicación'),
  (1, current_date - 2, '19:30', 'Preparar el partido',  'Sesión corta, buen ambiente'),
  (1, current_date + 1, '19:00', 'Juego colectivo',      null);

insert into incluye (id_entrenamiento, id_ejercicio, duracion, orden, repeticiones) values
  (1, 1, 15, 1, null), (1, 2, 15, 2, 3), (1, 3, 20, 3, null), (1, 6, 30, 4, null),
  (2, 1, 15, 1, null), (2, 4, 20, 2, 4), (2, 5, 25, 3, null), (2, 6, 30, 4, null),
  (3, 1, 10, 1, null), (3, 3, 25, 2, null), (3, 5, 20, 3, null),
  (4, 1, 15, 1, null), (4, 2, 10, 2, 2), (4, 6, 35, 3, null);

insert into lesion (id_jugador, tipo, zona, fecha_inicio, fecha_alta_prevista, fecha_alta_real, gravedad) values
  (6, 'Esguince',   'Tobillo derecho', current_date - 5,  current_date + 20, null,              'Moderada'),
  (3, 'Sobrecarga', 'Isquiotibiales',  current_date - 40, current_date - 30, current_date - 28, 'Leve');

-- Asistencia de los 3 entrenamientos ya hechos (Sergio lesionado = falta justificada)
insert into asistencia (id_jugador, id_entrenamiento, presente, justificada, retraso)
select j.id_jugador, e.id_entrenamiento,
       not ((j.id_jugador = 6 and e.id_entrenamiento >= 2) or (j.id_jugador = 8 and e.id_entrenamiento = 1)),
       (j.id_jugador = 6 and e.id_entrenamiento >= 2),
       case when j.id_jugador = 2 and e.id_entrenamiento = 3 then 10 else 0 end
from jugador j cross join entrenamiento e
where e.id_entrenamiento <= 3;

insert into partido (fecha, competicion, jornada) values
  (current_date - 14, 'Liga Universitaria', 5),
  (current_date - 7,  'Liga Universitaria', 6),
  (current_date + 6,  'Liga Universitaria', 7);

insert into disputa (id_equipo, id_partido, local_visitante, puntos) values
  (1, 1, 'local', null),     (2, 1, 'visitante', 68),
  (1, 2, 'visitante', null), (3, 2, 'local', 74),
  (1, 3, 'local', null),     (4, 3, 'visitante', null);

insert into estadistica (id_jugador, id_partido, minutos, rebotes, pases_de_canasta, robos, tapones, perdidas, faltas,
  tiros_libres_intentados, tiros_libres_anotados, tiros_de_2_intentados, tiros_de_2_anotados,
  tiros_de_3_intentados, tiros_de_3_anotados) values
  -- Jornada 5
  (1, 1, 30, 3, 7, 2, 0, 3, 2,  4, 3,  6, 3,  5, 2),
  (2, 1, 28, 4, 2, 1, 0, 2, 3,  2, 2,  8, 4,  6, 2),
  (3, 1, 26, 6, 3, 1, 1, 1, 2,  2, 1,  9, 5,  3, 1),
  (4, 1, 18, 3, 1, 0, 0, 1, 1,  0, 0,  4, 2,  3, 1),
  (5, 1, 24, 8, 1, 1, 2, 2, 4,  4, 3,  7, 4,  0, 0),
  (6, 1, 22, 9, 0, 0, 3, 1, 3,  2, 1,  6, 3,  0, 0),
  (7, 1, 12, 1, 3, 1, 0, 2, 1,  0, 0,  2, 1,  2, 0),
  (8, 1, 15, 2, 1, 0, 0, 0, 2,  2, 2,  3, 1,  2, 1),
  (9, 1, 10, 3, 0, 0, 1, 0, 1,  0, 0,  2, 1,  0, 0),
  (10,1, 15, 5, 0, 0, 1, 1, 2,  2, 1,  3, 1,  0, 0),
  -- Jornada 6
  (1, 2, 32, 2, 6, 1, 0, 4, 3,  2, 2,  7, 3,  7, 2),
  (2, 2, 30, 3, 1, 2, 0, 3, 2,  3, 2,  6, 2,  8, 3),
  (3, 2, 25, 5, 2, 0, 0, 2, 3,  0, 0,  8, 4,  4, 1),
  (4, 2, 20, 2, 1, 1, 0, 1, 2,  2, 1,  3, 1,  4, 1),
  (5, 2, 22, 7, 2, 0, 1, 2, 4,  2, 2,  6, 3,  0, 0),
  (6, 2, 18, 6, 0, 0, 2, 2, 4,  4, 2,  5, 2,  0, 0),
  (7, 2, 10, 0, 2, 0, 0, 1, 0,  0, 0,  1, 0,  2, 0),
  (8, 2, 13, 1, 0, 1, 0, 0, 1,  0, 0,  2, 1,  3, 1),
  (9, 2, 12, 4, 0, 0, 1, 1, 2,  2, 1,  2, 1,  0, 0),
  (10,2, 18, 6, 1, 0, 1, 1, 3,  0, 0,  4, 2,  0, 0);

-- El marcador propio = suma de puntos de los jugadores (84-68 y 72-74)
update disputa d
set puntos = (select sum(tiros_libres_anotados + 2*tiros_de_2_anotados + 3*tiros_de_3_anotados)
              from estadistica s where s.id_partido = d.id_partido)
where d.id_equipo = 1 and d.id_partido in (1, 2);
