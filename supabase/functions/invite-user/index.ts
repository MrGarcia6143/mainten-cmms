// ============================================================
//  MAINTEN CMMS — Edge Function: invite-user
//  Crea un usuario en Supabase Auth y su perfil en una sola llamada.
//  Solo puede ser llamada por un admin autenticado.
//
//  Deploy: supabase functions deploy invite-user
//  Variables de entorno requeridas en Supabase Dashboard → Functions:
//    SITE_URL = https://tu-dominio.pages.dev  (sin slash final)
// ============================================================

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const CORS = {
  'Access-Control-Allow-Origin': Deno.env.get('SITE_URL') ?? 'http://localhost:5050',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

Deno.serve(async (req: Request) => {
  // Preflight CORS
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
    if (callerProfile.rol !== 'admin') return json({ error: 'Solo administradores pueden invitar usuarios' }, 403)

    // Parsear body
    const { email, nombre, apellido, rol, sede_id, telefono } = await req.json()

    if (!email || !nombre || !rol) {
      return json({ error: 'Los campos email, nombre y rol son obligatorios' }, 400)
    }

    const rolesValidos = ['admin', 'supervisor', 'tecnico']
    if (!rolesValidos.includes(rol)) {
      return json({ error: `Rol inválido. Debe ser uno de: ${rolesValidos.join(', ')}` }, 400)
    }

    const siteUrl = Deno.env.get('SITE_URL') ?? 'http://localhost:5050'

    // Invitar usuario (Supabase envía email con magic link)
    const { data: invite, error: inviteErr } = await sb.auth.admin.inviteUserByEmail(email, {
      redirectTo: `${siteUrl}/cambiar-password.html`,
    })

    if (inviteErr) {
      const msg = inviteErr.message.includes('already been registered')
        ? 'Este correo ya está registrado en el sistema'
        : inviteErr.message
      return json({ error: msg }, 400)
    }

    // Crear perfil del nuevo usuario
    const { error: insertErr } = await sb.from('perfiles').insert({
      id:                    invite.user.id,
      empresa_id:            callerProfile.empresa_id,
      sede_id:               sede_id || null,
      nombre,
      apellido:              apellido || null,
      rol,
      telefono:              telefono || null,
      activo:                true,
      debe_cambiar_password: true,
    })

    if (insertErr) {
      // Revertir: borrar el usuario de auth para no dejar huérfanos
      const { error: deleteErr } = await sb.auth.admin.deleteUser(invite.user.id)
      if (deleteErr) {
        console.error('ROLLBACK FAILED — usuario huérfano:', invite.user.id, deleteErr)
      }
      return json({ error: 'Error al crear perfil: ' + insertErr.message }, 500)
    }

    return json({ success: true, userId: invite.user.id })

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
