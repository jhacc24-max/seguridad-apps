-- Revisión de seguridad de Supabase. SOLO LECTURA (no cambia nada).
-- Correr en el SQL Editor o con el conector (execute_sql) del proyecto. Empezar por el de PRUEBAS.
-- Complementa a Database > Advisors > Security (motor abierto: supabase/splinter).

-- 1) Tablas de esquemas expuestos SIN RLS  → 🔴 si tienen datos de clientes
select n.nspname as esquema, c.relname as tabla, 'sin RLS' as problema
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where c.relkind in ('r','p') and n.nspname in ('public','api')
  and not c.relrowsecurity
order by 1,2;

-- 2) Políticas que dejan pasar a cualquiera (using/with check = true) → revisar una por una
select schemaname as esquema, tablename as tabla, policyname as politica, cmd as accion, roles,
       qual as usando, with_check as comprobando
from pg_policies
where schemaname in ('public','api')
  and (coalesce(qual,'') in ('true','(true)') or coalesce(with_check,'') in ('true','(true)'))
order by 1,2;

-- 3) UPDATE sin WITH CHECK (permite cambiar el dueño de la fila)
select schemaname, tablename, policyname
from pg_policies
where schemaname in ('public','api') and cmd in ('UPDATE','ALL') and with_check is null;

-- 4) Tablas con RLS activado pero SIN ninguna política (nadie entra; a veces es un error)
select n.nspname, c.relname
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where c.relkind = 'r' and n.nspname in ('public','api') and c.relrowsecurity
  and not exists (select 1 from pg_policies p where p.schemaname = n.nspname and p.tablename = c.relname);

-- 5) Funciones SECURITY DEFINER en esquemas expuestos (saltan RLS) y si fijan search_path
select n.nspname as esquema, p.proname as funcion,
       coalesce(array_to_string(p.proconfig, ','), 'SIN search_path') as config,
       has_function_privilege('anon', p.oid, 'execute') as anon_puede_ejecutar
from pg_proc p join pg_namespace n on n.oid = p.pronamespace
where p.prosecdef and n.nspname in ('public','api')
order by 1,2;

-- 6) Vistas que no respetan RLS (sin security_invoker)
select n.nspname, c.relname as vista
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where c.relkind = 'v' and n.nspname in ('public','api')
  and not coalesce(c.reloptions::text ilike '%security_invoker=true%' or c.reloptions::text ilike '%security_invoker=on%', false);

-- 7) Permisos directos del rol anon (lo que puede hacer alguien sin iniciar sesión)
select table_schema, table_name, string_agg(privilege_type, ', ') as permisos
from information_schema.role_table_grants
where grantee = 'anon' and table_schema in ('public','api')
group by 1,2 order by 1,2;

-- 8) Buckets públicos de Storage (cualquiera con el enlace ve los archivos)
select id as bucket, public, file_size_limit, allowed_mime_types
from storage.buckets order by public desc, id;

-- 9) Columnas que suenan a datos personales o secretos (para decidir cifrado/acceso)
select table_schema, table_name, column_name
from information_schema.columns
where table_schema in ('public','api')
  and column_name ~* '(dni|ruc|telefono|celular|phone|email|correo|direccion|address|tarjeta|card|password|clave|token|secret|receta|diagnost)'
order by 1,2,3;

-- 10) Extensiones instaladas en public (mejor en un esquema 'extensions')
select extname, n.nspname from pg_extension e join pg_namespace n on n.oid = e.extnamespace where n.nspname = 'public';
