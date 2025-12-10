# Supabase Edge Function 설정 가이드 (FCM 푸시 알림)

## 1. 사전 준비

### 1.1 Supabase CLI 설치

```bash
# npm이 설치되어 있어야 합니다
npm install -g supabase
```

### 1.2 Supabase CLI 로그인

```bash
supabase login
```

브라우저가 열리면 Supabase 계정으로 로그인합니다.

## 2. 프로젝트 초기화

### 2.1 프로젝트 디렉토리에서 Supabase 초기화

```bash
cd viraen
supabase init
```

Deno를 사용할지 물어보면 `y`를 입력합니다.

### 2.2 Supabase 프로젝트와 연결

```bash
supabase link --project-ref [YOUR_PROJECT_REF]
```

`[YOUR_PROJECT_REF]`는 Supabase Dashboard > Settings > General에서 확인할 수 있습니다.
또는 프로젝트를 선택하라는 프롬프트가 나타나면 선택합니다.

## 3. Edge Function 생성

### 3.1 함수 생성

```bash
supabase functions new send-push-notification
```

이 명령어는 `supabase/functions/send-push-notification/index.ts` 파일을 생성합니다.

## 4. Edge Function 코드 작성

`supabase/functions/send-push-notification/index.ts` 파일을 다음과 같이 작성합니다:

```typescript
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const FCM_SERVER_KEY = Deno.env.get('FCM_SERVER_KEY') || ''

serve(async (req) => {
  try {
    // CORS 헤더 설정
    const corsHeaders = {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
    }

    // OPTIONS 요청 처리 (CORS preflight)
    if (req.method === 'OPTIONS') {
      return new Response('ok', { headers: corsHeaders })
    }

    // 요청 본문 파싱
    const { fcm_token, title, body, chat_id } = await req.json()

    if (!fcm_token || !title || !body) {
      return new Response(
        JSON.stringify({ error: '필수 파라미터가 누락되었습니다.' }),
        { 
          status: 400, 
          headers: { ...corsHeaders, 'Content-Type': 'application/json' } 
        }
      )
    }

    // FCM 서버 키 확인
    if (!FCM_SERVER_KEY) {
      return new Response(
        JSON.stringify({ error: 'FCM 서버 키가 설정되지 않았습니다.' }),
        { 
          status: 500, 
          headers: { ...corsHeaders, 'Content-Type': 'application/json' } 
        }
      )
    }

    // FCM API로 푸시 알림 전송
    const fcmResponse = await fetch('https://fcm.googleapis.com/fcm/send', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `key=${FCM_SERVER_KEY}`,
      },
      body: JSON.stringify({
        to: fcm_token,
        notification: {
          title: title,
          body: body,
        },
        data: {
          chat_id: chat_id?.toString() || '',
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
        },
        priority: 'high',
      }),
    })

    const fcmResult = await fcmResponse.json()

    if (!fcmResponse.ok) {
      return new Response(
        JSON.stringify({ error: 'FCM 전송 실패', details: fcmResult }),
        { 
          status: 500, 
          headers: { ...corsHeaders, 'Content-Type': 'application/json' } 
        }
      )
    }

    return new Response(
      JSON.stringify({ success: true, result: fcmResult }),
      { 
        status: 200, 
        headers: { ...corsHeaders, 'Content-Type': 'application/json' } 
      }
    )
  } catch (error) {
    return new Response(
      JSON.stringify({ error: error.message }),
      { 
        status: 500, 
        headers: { 
          'Access-Control-Allow-Origin': '*',
          'Content-Type': 'application/json' 
        } 
      }
    )
  }
})
```

## 5. FCM 서버 키 설정

### 5.1 Firebase Console에서 서버 키 가져오기

1. [Firebase Console](https://console.firebase.google.com/)에 접속
2. 프로젝트 선택 (또는 새 프로젝트 생성)
3. 프로젝트 설정 > 클라우드 메시징 탭
4. "서버 키" 복사

### 5.2 Supabase Secrets에 저장

```bash
supabase secrets set FCM_SERVER_KEY=YOUR_FCM_SERVER_KEY
```

`YOUR_FCM_SERVER_KEY`를 위에서 복사한 서버 키로 교체합니다.

## 6. Edge Function 배포

```bash
supabase functions deploy send-push-notification
```

## 7. Flutter 앱에서 사용

### 7.1 users 테이블에 fcm_token 컬럼 추가

Supabase Dashboard > SQL Editor에서 실행:

```sql
ALTER TABLE users ADD COLUMN IF NOT EXISTS fcm_token TEXT;
```

### 7.2 Flutter 앱 코드 수정

`main.dart`의 `_sendPushNotification` 함수 주석을 해제하고 사용합니다.

## 8. 로컬 테스트 (선택사항)

```bash
supabase functions serve send-push-notification
```

로컬에서 테스트할 수 있습니다.

## 참고사항

- Edge Function은 Deno 런타임을 사용합니다
- FCM 서버 키는 절대 클라이언트 코드에 포함하지 마세요
- 프로덕션 환경에서는 CORS 설정을 더 엄격하게 해야 합니다
- FCM 토큰은 앱 시작 시 또는 로그인 시 업데이트해야 합니다

