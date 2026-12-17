// Deploy with `supabase functions deploy project-assistant`.
// Configure GEMINI_API_KEY and (optionally) GEMINI_MODEL as Edge Function secrets.
import { serve } from 'https://deno.land/std@0.224.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const cors = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type', 'Access-Control-Allow-Methods': 'POST, OPTIONS' }
serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors })
  try {
    const auth = req.headers.get('Authorization')
    if (!auth) return Response.json({ error: 'Sign in required.' }, { status: 401, headers: cors })
    const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_ANON_KEY')!, { global: { headers: { Authorization: auth } } })
    const { data: { user }, error: userError } = await supabase.auth.getUser()
    if (userError || !user) return Response.json({ error: 'Sign in required.' }, { status: 401, headers: cors })
    const body = await req.json()
    const message = String(body.message || '').slice(0, 4000)
    const phase = String(body.phase || 'empathize').slice(0, 30)
    const context = body.context && typeof body.context === 'object' ? body.context : null
    if (!message.trim()) return Response.json({ error: 'Add a question first.' }, { status: 400, headers: cors })
    const apiKey = Deno.env.get('GEMINI_API_KEY')
    if (!apiKey) return Response.json({ error: 'The project assistant is not configured yet.' }, { status: 503, headers: cors })
    const model = Deno.env.get('GEMINI_MODEL') || 'gemini-3.8-flash'
    const contextText = context ? `The student chose to share this project context: ${JSON.stringify(context).slice(0, 6000)}` : 'No private project context was shared.'
    const prompt = `You are a kind Design Thinking coach for students. Do not write their project documentation for them or claim certainty. Offer helpful questions and options, and label suggestions as suggestions. Current phase: ${phase}. ${contextText}\nStudent asks: ${message}`
    const response = await fetch('https://generativelanguage.googleapis.com/v1beta/interactions', {
      method: 'POST', headers: { 'content-type': 'application/json', 'x-goog-api-key': apiKey },
      body: JSON.stringify({ model, input: prompt, store: false }),
    })
    if (!response.ok) return Response.json({ error: 'The assistant could not respond right now.' }, { status: 502, headers: cors })
    const result = await response.json()
    const reply = result.output_text || result.steps?.flatMap((step: {type?:string;content?:{text?:string}[]}) => step.type === 'model_output' ? (step.content || []).map(part => part.text || '') : []).join('')
    if (!reply) return Response.json({ error: 'The assistant returned an empty suggestion.' }, { status: 502, headers: cors })
    return Response.json({ reply }, { headers: { ...cors, 'content-type': 'application/json' } })
  } catch {
    return Response.json({ error: 'The assistant could not respond right now.' }, { status: 500, headers: cors })
  }
})
