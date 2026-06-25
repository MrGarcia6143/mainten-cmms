// ============================================================
//  MAINTEN CMMS — Edge Function: delete-user
//  Elimina un usuario de Supabase Auth y su perfil.
//  Solo puede ser llamada por un admin autenticado.
//  No permite que un admin se elimine a sí mismo.
//
//  Deploy: supabase functions deploy delete-user
// ============================================================

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const CORS = {
  'Access-Control-Allow-Origin': Deno.env.get('SITE_URL') ?? 'http://localhost:5050',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: CORS })
  }

  try {
    const authHeader = req.headers.get('Authorization')
    if (!authHeader) return json({ error: 'Sin autorización' }, 401)

    // Cliente con service_role para operaciones de admin
    const sb = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
      { auth: { autoRefreshToken: false, persistSession: false } }
    )

    // Verificar identidad del llamante con su JWT
    const sbCaller = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_ANON_KEY')!,
      { global: { headers: { Authorization: authHeader } } }
    )

    const { data: { user: caller } } = await sbCaller.auth.getUser()
    if (!caller) return json({ error: 'No autenticado' }, 401)

    // Verificar que el llamante es admin
    const { data: callerProfile, error: profileErr } = await sb
      .from('perfiles')
      .select('rol, empresa_id')
      .eq('id', caller.id)
      .single()

    if (profileErr || !callerProfile) return json({ error: 'Perfil no encontrado' }, 403)
    if (callerProfile.rol !== 'admin') return json({ error: 'Solo administradores pueden eliminar usuarios' }, 403)

    const { userId } = await req.json()

    if (!userId) return json({ error: 'userId es obligatorio' }, 400)

    // Impedir auto-eliminación
    if (userId === caller.id) return json({ error: 'No puedes eliminarte a ti mismo' }, 400)

    // Verificar que el usuario a eliminar pertenece a la misma empresa (multi-tenancy)
    const { data: targetProfile } = await sb
      .from('perfiles')
      .select('empresa_id')
      .eq('id', userId)
      .single()

    if (!targetProfile || targetProfile.empresa_id !== callerProfile.empresa_id) {
      return json({ error: 'Usuario no encontrado en tu empresa' }, 403)
    }

    // Eliminar perfil primero (por si no hay CASCADE configurado)
    await sb.from('perfiles').delete().eq('id', userId)

    // Eliminar usuario de Supabase Auth
    const { error: deleteErr } = await sb.auth.admin.deleteUser(userId)
    if (deleteErr) return json({ error: deleteErr.message }, 500)

    return json({ success: true })

  } catch (err) {
    return json({ error: String(err) }, 500)
  }
})

function json(body: object, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, 'Content-Type': 'application/json' },
  })
}
