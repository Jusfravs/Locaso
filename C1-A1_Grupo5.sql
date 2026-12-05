/* =====================================================================
   BASE DE DATOS II - RdA 2 - C1-A1 - TALLER EN GRUPO
   Matriz de roles y permisos del "Instituto Tecnológico Andino" (ficticio)
   Miércoles 02/12/2026 - Entrega en Moodle: hoy hasta las 23:59
   ---------------------------------------------------------------------
   EL CASO
     Es la misma base académica de la Fase 1, ahora en un esquema propio
     (academico) y con menos datos. Hoy TODAS las personas del instituto
     y la aplicación web se conectan como postgres. El rectorado les pide
     aplicar el principio de mínimo privilegio con estos perfiles:

     Perfil              Qué debe poder hacer
     ------------------  ---------------------------------------------------
     Secretaría          Gestiona estudiantes y matrículas (consultar,
     académica           registrar y modificar). Consulta carreras, periodos,
                         asignaturas, cursos, docentes y calificaciones.
                         No ve pagos. No borra nada.
     Docente             Consulta cursos, asignaturas, periodos y matrículas.
                         De estudiantes solo ve id, nombres, apellidos y email
                         (NO la cédula). Registra calificaciones y solo puede
                         modificar la columna nota.
     Tesorería           Consulta y registra pagos; de un pago solo puede
                         modificar el estado. De estudiantes ve id, cédula,
                         nombres, apellidos y estado. Consulta periodos.
                         No ve calificaciones.
     Reportes            Solo lectura de TODAS las tablas del esquema,
                         incluidas las que se creen en el futuro.
     Aplicación web      Cuenta del Back End: consulta, registra y modifica
                         en todas las tablas; nunca borra, vacía ni cambia
                         la estructura. Máximo 20 conexiones.

   ANTES DE EMPEZAR
     1. Abran este archivo en VS Code y reemplacen en TODO el archivo
        g5 por g y el número de su grupo (Ctrl+H → Reemplazar todo).
        Ejemplo, grupo 3:  g5_secretaria → g3_secretaria - instituto_g5 → instituto_g3
     2. Copien el archivo ya modificado al Query Tool de pgAdmin.
     3. Ejecuten UN bloque a la vez (selecciónenlo y pulsen F5).
   ===================================================================== */


/* ---------------------------------------------------------------------
   PASO 0 - Crear la base del grupo (conectados a la base "postgres")
   --------------------------------------------------------------------- */
DROP DATABASE IF EXISTS instituto_g5 WITH (FORCE);
CREATE DATABASE instituto_g5;
-- Ahora: clic derecho en instituto_g5 → Query Tool, y sigan desde el PASO 1.


/* ---------------------------------------------------------------------
   PASO 1 - Esquema, tablas, datos y función de pruebas (en instituto_g5)
   Borra los roles del grupo si ya existían: pueden repetir desde cero.
   --------------------------------------------------------------------- */
DO $$
DECLARE r text;
BEGIN
  FOR r IN SELECT rolname FROM pg_roles WHERE rolname LIKE 'g5\_%' ORDER BY rolcanlogin DESC LOOP
    EXECUTE format('DROP OWNED BY %I', r);
    EXECUTE format('DROP ROLE %I', r);
  END LOOP;
END $$;

DROP SCHEMA IF EXISTS academico, reportes CASCADE;
CREATE SCHEMA academico;

CREATE TABLE academico.carreras (
    carrera_id  int PRIMARY KEY,
    nombre      varchar(60) NOT NULL UNIQUE,
    modalidad   varchar(12) NOT NULL
);
CREATE TABLE academico.periodos (
    periodo_id    int PRIMARY KEY,
    codigo        varchar(7) NOT NULL UNIQUE,
    fecha_inicio  date NOT NULL,
    fecha_fin     date NOT NULL
);
CREATE TABLE academico.docentes (
    docente_id  int PRIMARY KEY,
    nombres     varchar(80)  NOT NULL,
    email       varchar(120) NOT NULL UNIQUE,
    carrera_id  int NOT NULL REFERENCES academico.carreras (carrera_id)
);
CREATE TABLE academico.estudiantes (
    estudiante_id  int PRIMARY KEY,
    cedula         varchar(10)  NOT NULL UNIQUE,
    nombres        varchar(60)  NOT NULL,
    apellidos      varchar(60)  NOT NULL,
    email          varchar(120) NOT NULL UNIQUE,
    carrera_id     int NOT NULL REFERENCES academico.carreras (carrera_id),
    fecha_ingreso  date NOT NULL,
    estado         varchar(10) NOT NULL
);
CREATE TABLE academico.asignaturas (
    asignatura_id  int PRIMARY KEY,
    codigo         varchar(8)  NOT NULL UNIQUE,
    nombre         varchar(80) NOT NULL,
    creditos       int NOT NULL,
    carrera_id     int NOT NULL REFERENCES academico.carreras (carrera_id)
);
CREATE TABLE academico.cursos (
    curso_id       int PRIMARY KEY,
    asignatura_id  int NOT NULL REFERENCES academico.asignaturas (asignatura_id),
    periodo_id     int NOT NULL REFERENCES academico.periodos (periodo_id),
    docente_id     int NOT NULL REFERENCES academico.docentes (docente_id),
    paralelo       varchar(2) NOT NULL
);
CREATE TABLE academico.matriculas (
    matricula_id     int PRIMARY KEY,
    estudiante_id    int NOT NULL REFERENCES academico.estudiantes (estudiante_id),
    curso_id         int NOT NULL REFERENCES academico.cursos (curso_id),
    fecha_matricula  date NOT NULL,
    estado           varchar(10) NOT NULL
);
CREATE TABLE academico.calificaciones (
    calificacion_id  int PRIMARY KEY,
    matricula_id     int NOT NULL REFERENCES academico.matriculas (matricula_id),
    componente       varchar(10)  NOT NULL,
    nota             numeric(4,2) NOT NULL,
    fecha_registro   timestamp    NOT NULL
);
CREATE TABLE academico.pagos (
    pago_id        int PRIMARY KEY,
    estudiante_id  int NOT NULL REFERENCES academico.estudiantes (estudiante_id),
    periodo_id     int NOT NULL REFERENCES academico.periodos (periodo_id),
    fecha_pago     timestamp    NOT NULL,
    monto          numeric(8,2) NOT NULL,
    metodo         varchar(15)  NOT NULL,
    estado         varchar(10)  NOT NULL
);

INSERT INTO academico.carreras VALUES
 (1,'Desarrollo de Software','PRESENCIAL'), (2,'Redes y Telecomunicaciones','PRESENCIAL'),
 (3,'Diseño Gráfico','HÍBRIDA'), (4,'Administración de Empresas','EN LÍNEA'),
 (5,'Contabilidad','PRESENCIAL'), (6,'Marketing Digital','EN LÍNEA'),
 (7,'Gastronomía','PRESENCIAL'), (8,'Turismo','HÍBRIDA'),
 (9,'Enfermería','PRESENCIAL'), (10,'Electricidad','PRESENCIAL');

INSERT INTO academico.periodos
SELECT p, (2021 + (p - 1) / 2) || '-' || (1 + (p - 1) % 2),
       make_date(2021 + (p - 1) / 2, CASE WHEN p % 2 = 1 THEN 4 ELSE 10 END, 1),
       make_date(2021 + (p - 1) / 2, CASE WHEN p % 2 = 1 THEN 4 ELSE 10 END, 1) + 150
FROM generate_series(1, 10) AS p;

INSERT INTO academico.docentes
SELECT g, 'Docente ' || g, 'docente' || g || '@instituto.edu.ec', 1 + g % 10
FROM generate_series(1, 30) AS g;

INSERT INTO academico.estudiantes
SELECT g, lpad((1700000000 + g * 37)::text, 10, '0'),
       (ARRAY['Ana','Luis','María','Carlos','Sofía','Diego','Valeria','Jorge','Camila','Andrés'])[1 + g % 10],
       (ARRAY['González','Pérez','Torres','Vera','Moreno','Castillo','Chávez','Andrade','Paredes','Salazar'])[1 + (g / 10) % 10],
       'estudiante' || g || '@instituto.edu.ec', 1 + g % 10, DATE '2021-04-01' + g % 1500,
       CASE WHEN g % 20 = 0 THEN 'GRADUADO' WHEN g % 10 = 3 THEN 'RETIRADO' ELSE 'ACTIVO' END
FROM generate_series(1, 500) AS g;

INSERT INTO academico.asignaturas
SELECT g, 'ASG' || lpad(g::text, 4, '0'), 'Asignatura ' || g, 2 + g % 4, 1 + g % 10
FROM generate_series(1, 60) AS g;

INSERT INTO academico.cursos
SELECT (p - 1) * 60 + a, a, p, 1 + (a * 7 + p) % 30, 'A'
FROM generate_series(9, 10) AS p CROSS JOIN generate_series(1, 60) AS a;

INSERT INTO academico.matriculas
SELECT g, 1 + (g * 7) % 500, 480 + 1 + (g * 13) % 120, DATE '2025-03-20' + g % 15,
       CASE WHEN g % 10 < 7 THEN 'APROBADA' WHEN g % 10 < 9 THEN 'REPROBADA' ELSE 'RETIRADA' END
FROM generate_series(1, 3000) AS g;

INSERT INTO academico.calificaciones
SELECT (m - 1) * 3 + k, m, (ARRAY['PARCIAL1','PARCIAL2','EXAMEN'])[k],
       round((4 + ((m * 31 + k * 17) % 60) / 10.0)::numeric, 2),
       TIMESTAMP '2025-05-01' + (k * 45) * INTERVAL '1 day'
FROM generate_series(1, 3000) AS m CROSS JOIN generate_series(1, 3) AS k;

INSERT INTO academico.pagos
SELECT g, 1 + (g * 11) % 500, 9 + g % 2, TIMESTAMP '2025-04-01' + (g % 120) * INTERVAL '1 day',
       round((150 + (g * 37) % 300)::numeric, 2),
       (ARRAY['TRANSFERENCIA','TARJETA','EFECTIVO'])[1 + g % 3],
       CASE WHEN g % 25 = 0 THEN 'PENDIENTE' WHEN g % 40 = 0 THEN 'ANULADO' ELSE 'PAGADO' END
FROM generate_series(1, 1500) AS g;

-- Función de apoyo para las pruebas: ejecuta una sentencia COMO otro rol,
-- deshace cualquier cambio y devuelve PERMITIDO o DENEGADO con el mensaje.
CREATE OR REPLACE FUNCTION public.probar(p_rol text, p_sql text)
RETURNS TABLE (rol text, sentencia text, resultado text)
LANGUAGE plpgsql AS $$
BEGIN
  rol := p_rol;
  sentencia := p_sql;
  BEGIN
    EXECUTE format('SET LOCAL ROLE %I', p_rol);
    EXECUTE p_sql;
    RAISE EXCEPTION USING ERRCODE = 'PZ001', MESSAGE = 'deshacer';
  EXCEPTION
    WHEN SQLSTATE 'PZ001'       THEN resultado := 'PERMITIDO';
    WHEN insufficient_privilege THEN resultado := 'DENEGADO: ' || SQLERRM;
    WHEN OTHERS                 THEN resultado := 'ERROR: ' || SQLERRM;
  END;
  RETURN NEXT;
END $$;

-- Comprobación: 9 tablas con datos
SELECT 'carreras' AS tabla, count(*) AS filas FROM academico.carreras
UNION ALL SELECT 'periodos', count(*) FROM academico.periodos
UNION ALL SELECT 'docentes', count(*) FROM academico.docentes
UNION ALL SELECT 'estudiantes', count(*) FROM academico.estudiantes
UNION ALL SELECT 'asignaturas', count(*) FROM academico.asignaturas
UNION ALL SELECT 'cursos', count(*) FROM academico.cursos
UNION ALL SELECT 'matriculas', count(*) FROM academico.matriculas
UNION ALL SELECT 'calificaciones', count(*) FROM academico.calificaciones
UNION ALL SELECT 'pagos', count(*) FROM academico.pagos;


/* =====================================================================
   PASO 2 - ROLES DE GRUPO, USUARIOS Y MEMBRESÍAS
   Regla del taller: los permisos se dan SOLO a los roles de grupo
   (sin LOGIN). Las personas reciben la membresía del grupo.
   El perfil de Secretaría está resuelto como modelo; completen el resto.
   ===================================================================== */

-- 2.1 Roles de grupo (NOLOGIN)
CREATE ROLE g5_secretaria NOLOGIN;
CREATE ROLE g5_docente NOLOGIN;
CREATE ROLE g5_tesoreria NOLOGIN;
CREATE ROLE g5_reportes NOLOGIN;

-- 2.2 Usuarios (LOGIN), uno por perfil, con contraseña
CREATE ROLE g5_sec1 LOGIN PASSWORD 'Sec1*g52026';
CREATE ROLE g5_doc1 LOGIN PASSWORD 'Doc1*g52026';
CREATE ROLE g5_tes1 LOGIN PASSWORD 'Tes1*g52026';
CREATE ROLE g5_rep1 LOGIN PASSWORD 'Rep1*g52026';
-- Cuenta de la aplicación web (una sola cuenta, sin grupo)
CREATE ROLE g5_app LOGIN PASSWORD 'App*g52026' CONNECTION LIMIT 20;

-- 2.3 Membresías
GRANT g5_secretaria TO g5_sec1;
GRANT g5_docente   TO g5_doc1;
GRANT g5_tesoreria TO g5_tes1;
GRANT g5_reportes  TO g5_rep1;


/* =====================================================================
   PASO 3 - LA PUERTA Y EL PISO: CONNECT Y USAGE
   ===================================================================== */

-- 3.1 Nadie entra a la base salvo los grupos autorizados
REVOKE CONNECT ON DATABASE instituto_g5 FROM PUBLIC;
GRANT  CONNECT ON DATABASE instituto_g5 TO g5_secretaria;
GRANT  CONNECT ON DATABASE instituto_g5 TO g5_docente, g5_tesoreria, g5_reportes, g5_app;

-- 3.2 Acceso al esquema academico
GRANT USAGE ON SCHEMA academico TO g5_secretaria;
GRANT USAGE ON SCHEMA academico TO g5_docente, g5_tesoreria, g5_reportes, g5_app;


/* =====================================================================
   PASO 4 - PERMISOS DE TABLA Y DE COLUMNA (según la tabla de perfiles)
   ===================================================================== */

-- 4.1 Secretaría académica (modelo resuelto)
GRANT SELECT, INSERT, UPDATE ON academico.estudiantes, academico.matriculas TO g5_secretaria;
GRANT SELECT ON academico.carreras, academico.periodos, academico.asignaturas,
                academico.cursos, academico.docentes, academico.calificaciones TO g5_secretaria;

-- 4.2 Docente
GRANT SELECT ON academico.cursos, academico.asignaturas, academico.periodos, academico.matriculas TO g5_docente;
GRANT SELECT (estudiante_id, nombres, apellidos, email) ON academico.estudiantes TO g5_docente;
GRANT SELECT, INSERT ON academico.calificaciones TO g5_docente;
GRANT UPDATE (nota) ON academico.calificaciones TO g5_docente;

-- 4.3 Tesorería
GRANT SELECT, INSERT ON academico.pagos TO g5_tesoreria;
GRANT UPDATE (estado) ON academico.pagos TO g5_tesoreria;
GRANT SELECT (estudiante_id, cedula, nombres, apellidos, estado) ON academico.estudiantes TO g5_tesoreria;
GRANT SELECT ON academico.periodos TO g5_tesoreria;

-- 4.4 Reportes: lectura de todo lo que existe HOY...
GRANT SELECT ON ALL TABLES IN SCHEMA academico TO g5_reportes;
-- ...y de lo que se cree MAÑANA
ALTER DEFAULT PRIVILEGES IN SCHEMA academico GRANT SELECT ON TABLES TO g5_reportes;

-- 4.5 Aplicación web
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA academico TO g5_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA academico GRANT SELECT, INSERT, UPDATE ON TABLES TO g5_app;


/* =====================================================================
   PASO 5 - REQUISITO ESPECIAL DE SU GRUPO
   Busquen su número; escriban aquí el SQL y al menos dos pruebas.
   ---------------------------------------------------------------------
   G1 - Pasante de secretaría: usuario g5_pasante cuya contraseña vence el
        31/01/2027 (VALID UNTIL). Solo consulta estudiantes y registra
        matrículas (INSERT); no puede modificarlas. Usen un rol propio.
   G2 - Coordinador de carrera: usuario g5_coord, miembro de DOS grupos
        (docente y reportes) y con CONNECTION LIMIT 2. Demuestren que
        hereda los permisos de ambos.
   G3 - Auditor externo: rol g5_auditoria + usuario g5_aud1 que lee TODAS
        las tablas, pero de estudiantes no ve cédula ni email.
   G4 - Tabla nueva: después de los permisos, creen academico.becas
        (beca_id, estudiante_id, porcentaje, periodo_id). Demuestren que
        reportes y la app la ven SIN un GRANT nuevo, y den a tesorería
        permiso para registrar becas.
   G5 - Delegación: usuario g5_jefesec con SELECT sobre estudiantes
        WITH GRANT OPTION; él otorga ese permiso a g5_pasante. Luego
        revoquen al jefe con CASCADE y demuestren que el pasante también
        lo pierde.
   G6 - Vista como capa de seguridad: esquema reportes con la vista
        reportes.v_promedios_curso (curso_id, componente, promedio).
        Rol g5_directivos + usuario g5_dir1 que lee la vista pero NO las
        tablas de academico.
   G7 - Salida de un docente: g5_doc1 deja el instituto. Quítenle la
        membresía y el LOGIN (ALTER ROLE ... NOLOGIN) sin borrar el rol.
        Demuestren que ya no puede conectarse ni consultar, y expliquen
        en el informe por qué no se borra el rol.
   ===================================================================== */
-- G5 · Delegación de permisos (GRANT OPTION y REVOKE ... CASCADE)

-- 5.1 Usuarios del requisito. Necesitan entrar a la base y ver el esquema.
CREATE ROLE g5_jefesec LOGIN PASSWORD 'Jefe*g52026';
CREATE ROLE g5_pasante LOGIN PASSWORD 'Pas*g52026';
GRANT CONNECT ON DATABASE instituto_g5 TO g5_jefesec, g5_pasante;
GRANT USAGE   ON SCHEMA academico      TO g5_jefesec, g5_pasante;

-- 5.2 El jefe recibe SELECT sobre estudiantes con derecho a delegarlo
GRANT SELECT ON academico.estudiantes TO g5_jefesec WITH GRANT OPTION;

-- 5.3 El jefe delega: ejecutamos el GRANT COMO g5_jefesec (ejecuten estas 3 líneas juntas)
SET ROLE g5_jefesec;
GRANT SELECT ON academico.estudiantes TO g5_pasante;
RESET ROLE;

-- 5.4 Antes de revocar: ambos pueden consultar (debe dar PERMITIDO en los dos)
SELECT * FROM probar('g5_jefesec', 'SELECT * FROM academico.estudiantes LIMIT 5')
UNION ALL SELECT * FROM probar('g5_pasante', 'SELECT * FROM academico.estudiantes LIMIT 5');

-- 5.5 Se revoca al jefe con CASCADE: el permiso que él dio al pasante cae también
REVOKE SELECT ON academico.estudiantes FROM g5_jefesec CASCADE;

-- 5.6 Después de revocar: ambos DENEGADO  → Figura 5
SELECT * FROM probar('g5_jefesec', 'SELECT * FROM academico.estudiantes LIMIT 5')
UNION ALL SELECT * FROM probar('g5_pasante', 'SELECT * FROM academico.estudiantes LIMIT 5');

-- 5.7 Evidencia en el catálogo: no queda ningún permiso sobre estudiantes para ellos
SELECT a.grantee::regrole AS quien, a.grantor::regrole AS lo_dio, a.privilege_type, a.is_grantable
FROM aclexplode((SELECT relacl FROM pg_class WHERE oid = 'academico.estudiantes'::regclass)) a
WHERE a.grantee::regrole::text IN ('g5_jefesec', 'g5_pasante');   -- 0 filas = ya no tienen nada


/* =====================================================================
   PASO 6 - PRUEBAS DE ACCESO (evidencia para el informe)
   probar(rol, sentencia) ejecuta como ese rol y DESHACE los cambios.
   Mínimo 12 pruebas: al menos una permitida y una denegada por perfil,
   más las de la aplicación. Agreguen las de su requisito especial.
   ===================================================================== */

-- 6.1 Pruebas (dos de ejemplo; completen la lista)
SELECT * FROM probar('g5_sec1', 'SELECT * FROM academico.estudiantes LIMIT 5')
UNION ALL SELECT * FROM probar('g5_sec1', 'SELECT * FROM academico.pagos LIMIT 5')
UNION ALL SELECT * FROM probar('g5_sec1', 'DELETE FROM academico.matriculas WHERE matricula_id = 1')
UNION ALL SELECT * FROM probar('g5_doc1', 'UPDATE academico.calificaciones SET nota = 9 WHERE calificacion_id = 1')
UNION ALL SELECT * FROM probar('g5_doc1', 'SELECT cedula FROM academico.estudiantes')
UNION ALL SELECT * FROM probar('g5_doc1', 'UPDATE academico.calificaciones SET componente = ''X'' WHERE calificacion_id = 1')
UNION ALL SELECT * FROM probar('g5_tes1', 'UPDATE academico.pagos SET estado = ''ANULADO'' WHERE pago_id = 1')
UNION ALL SELECT * FROM probar('g5_tes1', 'SELECT * FROM academico.calificaciones LIMIT 5')
UNION ALL SELECT * FROM probar('g5_tes1', 'UPDATE academico.pagos SET monto = 1 WHERE pago_id = 1')
UNION ALL SELECT * FROM probar('g5_rep1', 'SELECT * FROM academico.pagos LIMIT 5')
UNION ALL SELECT * FROM probar('g5_rep1', 'INSERT INTO academico.carreras VALUES (99, ''Prueba'', ''EN LÍNEA'')')
UNION ALL SELECT * FROM probar('g5_app', 'INSERT INTO academico.carreras VALUES (99, ''Prueba'', ''EN LÍNEA'')')
UNION ALL SELECT * FROM probar('g5_app', 'DELETE FROM academico.pagos WHERE pago_id = 1')
UNION ALL SELECT * FROM probar('g5_app', 'TRUNCATE academico.calificaciones')
UNION ALL SELECT * FROM probar('g5_app', 'DROP TABLE academico.pagos');

-- 6.2 ¿Quién puede conectarse a la base?
SELECT rolname, has_database_privilege(rolname, 'instituto_g5', 'CONNECT') AS puede_conectarse
FROM pg_roles WHERE rolname LIKE 'g5\_%' ORDER BY rolname;

-- 6.3 Matriz real de permisos (cópienla al informe y compárenla con su matriz de diseño)
--     S/I/U/D = permiso en toda la tabla - s/u = solo algunas columnas - - = nada
SELECT g.rolname AS rol, c.relname AS tabla,
       CASE WHEN has_table_privilege(g.rolname, c.oid, 'SELECT') THEN 'S'
            WHEN has_any_column_privilege(g.rolname, c.oid, 'SELECT') THEN 's' ELSE '-' END
    || CASE WHEN has_table_privilege(g.rolname, c.oid, 'INSERT') THEN 'I' ELSE '-' END
    || CASE WHEN has_table_privilege(g.rolname, c.oid, 'UPDATE') THEN 'U'
            WHEN has_any_column_privilege(g.rolname, c.oid, 'UPDATE') THEN 'u' ELSE '-' END
    || CASE WHEN has_table_privilege(g.rolname, c.oid, 'DELETE') THEN 'D' ELSE '-' END AS permisos
FROM pg_roles g
CROSS JOIN pg_class c
WHERE ((g.rolname LIKE 'g5\_%' AND NOT g.rolcanlogin) OR g.rolname = 'g5_app')
  AND c.relkind IN ('r', 'v')
  AND c.relnamespace::regnamespace::text IN ('academico', 'reportes')
ORDER BY 1, 2;

-- 6.4 Usuarios y grupos del grupo (equivale a \du en psql)
SELECT r.rolname, r.rolcanlogin AS login, r.rolconnlimit AS max_conexiones, r.rolvaliduntil AS vence,
       ARRAY(SELECT g.rolname FROM pg_auth_members m JOIN pg_roles g ON g.oid = m.roleid
             WHERE m.member = r.oid) AS miembro_de
FROM pg_roles r WHERE r.rolname LIKE 'g5\_%' ORDER BY r.rolcanlogin, r.rolname;

/* ---------------------------------------------------------------------
   ENTREGA (un integrante sube por el grupo, hoy hasta las 23:59)
     - La plantilla del taller en PDF: matriz de diseño, capturas del
       PASO 6 (6.1 a 6.4), el requisito especial y las preguntas.
     - Este script completo, con el nombre C1-A1_GrupoN.sql.
   --------------------------------------------------------------------- */
