import { createClient } from 'jsr:@supabase/supabase-js@2'
import admin from 'npm:firebase-admin@12'
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"

console.log("Edge Function 시작됨!")

// 1. Firebase Admin 초기화
const serviceAccountStr = Deno.env.get('FIREBASE_SERVICE_ACCOUNT')
if (!serviceAccountStr) {
  throw new Error('FIREBASE_SERVICE_ACCOUNT 환경변수가 설정되지 않았습니다.')
}

const serviceAccount = JSON.parse(serviceAccountStr)

if (admin.apps.length === 0) {
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
  })
}

serve(async (req) => {
  // 2. CORS 설정 (앱/웹 어디서든 호출 가능하게)
  const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  }

  // Preflight 요청 처리
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    // 3. 요청 데이터 파싱
    const { user_id, title, body, chat_id } = await req.json()

    if (!user_id) throw new Error('user_id가 필요합니다.')

    // 4. Supabase Admin 클라이언트 생성
    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    )

    // 5. DB에서 토큰 조회
    const { data: user, error } = await supabaseAdmin
      .from('users')
      .select('fcm_token')
      .eq('id', user_id)
      .single()

    if (error || !user) {
      throw new Error(`유저를 찾을 수 없습니다. (ID: ${user_id})`)
    }
    
    if (!user.fcm_token) {
      throw new Error('해당 유저에게 FCM 토큰이 없습니다.')
    }

    // 6. FCM 메시지 구성 및 전송
    const message = {
      token: user.fcm_token,
      notification: {
        title: title || '알림',
        body: body || '내용 없음',
      },
      data: {
        chat_id: String(chat_id || ''),
      },
    }

    const response = await admin.messaging().send(message)

    // 7. 성공 응답
    return new Response(
      JSON.stringify({ success: true, messageId: response }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )

  } catch (error) {
    // 8. 에러 응답
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})
