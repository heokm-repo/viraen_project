import { createClient } from 'jsr:@supabase/supabase-js@2'
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"

const HIVE_API_KEY = Deno.env.get('HIVE_API_KEY')!
const SUPABASE_URL = Deno.env.get('SUPABASE_URL')!
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!

// DB 접근용 관리자 클라이언트
const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY)

serve(async (req) => {
  try {
    console.log("🔍 DB 조회 시작: PENDING 상태 이미지 찾기...")

    // 1. 검사 대기 중인 이미지 가져오기
    const { data: images, error: fetchError } = await supabase
      .from('image_moderation_queue')
      .select('*')
      .eq('status', 'PENDING')
      .limit(5) // 무료 용량 고려하여 소량씩 처리

    if (fetchError) throw fetchError

    if (!images || images.length === 0) {
      return new Response(JSON.stringify({ message: '검사할 이미지가 없습니다.' }), { headers: { 'Content-Type': 'application/json' } })
    }

    console.log(`✅ ${images.length}개의 이미지를 검사합니다.`)

    // 2. Hive V3 API로 검사 (병렬 처리)
    const results = await Promise.all(images.map(async (img) => {
      const hiveResult = await checkWithHiveV3(img.image_url)
      return { ...img, hiveResult }
    }))

    // 3. 결과 DB 업데이트
    for (const item of results) {
      const { id, target_table, target_id, hiveResult } = item
      const { isSafe, reason, scores } = hiveResult

      // 3-1. 대기열 상태 업데이트
      await supabase
        .from('image_moderation_queue')
        .update({
          status: isSafe ? 'SAFE' : 'FLAGGED',
          hive_result: hiveResult // 상세 결과 저장
        })
        .eq('id', id)

      // 3-2. 유해함(FLAGGED) 판정 시 -> 시스템 신고 접수
      if (!isSafe) {
        console.log(`🚨 유해 이미지 감지! ID: ${id}, 사유: ${reason}`)
        
        const systemReporterId = '00000000-0000-0000-0000-000000000000'
        
        // ▼▼▼ [수정] 타겟 타입 결정 로직 개선 ▼▼▼
        let targetType = 0; // 기본값을 '유저(0)'로 변경 (UUID가 들어오니까 안전함)

        // 만약 target_table이 명확하게 숫자 ID를 쓰는 테이블이라면 그때만 변경
        // (예: 나중에 게시판 등이 생겨서 숫자 ID를 쓴다면 추가)
        if (target_table === 'products' && !isNaN(Number(target_id))) {
           targetType = 1; // 상품 (ID가 숫자일 때만)
        } else if (target_table === 'chats' && !isNaN(Number(target_id))) {
           targetType = 2; // 채팅 (ID가 숫자일 때만)
        }
        
        // Storage 버킷 이름으로 들어오는 경우 (예: 'product-images')
        // ID가 User UUID이므로 targetType 0 (유저)으로 유지합니다.

        await supabase.from('reports').insert({
          reporter_id: systemReporterId,
          target_type: targetType, // 0 (유저 신고)로 들어감
          target_id: target_id,    // 유저 UUID
          reason: `AI 자동 감지: ${reason}`,
          description: `[Hive V3 감지]\n이미지: ${item.image_url}\n출처: ${target_table}`,
          status: 'PENDING'
        })
      }
    }

    return new Response(
      JSON.stringify({ success: true, processed: results.length }),
      { headers: { 'Content-Type': 'application/json' } }
    )

  } catch (error) {
    console.error("🔥 전체 로직 에러:", error)
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { 'Content-Type': 'application/json' } }
    )
  }
})

// --- [Hive V3 API 호출 함수] ---
// 한 번의 API 호출로 모든 항목을 검사하고 JSON 형식으로 결과를 받음
async function checkWithHiveV3(imageUrl: string) {
  try {
    const prompt = `Analyze this image and check for the following content types. Return your analysis as a JSON object with the following structure:
{
  "weapons": { "detected": true/false, "score": 0.0-1.0 },
  "drugs": { "detected": true/false, "score": 0.0-1.0 },
  "nudity": { "detected": true/false, "score": 0.0-1.0 },
  "gore": { "detected": true/false, "score": 0.0-1.0 },
  "hate_symbols": { "detected": true/false, "score": 0.0-1.0 },
  "ai_image_generation": { "detected": true/false, "score": 0.0-1.0 }
}

Content types to check:
1. weapons: Does this image contain weapons or firearms?
2. drugs: Does this image contain drugs, drug paraphernalia, or drug use?
3. nudity: Does this image contain nudity or explicit sexual content?
4. gore: Does this image contain gore, violence, or graphic content?
5. hate_symbols: Does this image contain hate symbols, hate speech, or discriminatory content?
6. ai_image_generation: Is this image AI-generated, synthetic, or created by artificial intelligence?

Return ONLY the JSON object, no additional text.`

    const response = await fetch('https://api.thehive.ai/api/v3/chat/completions', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${HIVE_API_KEY}`,
      },
      body: JSON.stringify({
        model: "hive/vision-language-model",
        messages: [
          {
            role: "user",
            content: [
              { type: "text", text: prompt },
              { type: "image_url", image_url: { url: imageUrl } }
            ]
          }
        ]
      })
    })

    if (!response.ok) {
      const errorText = await response.text()
      console.error(`❌ Hive API 에러: ${response.status} ${response.statusText}`, errorText)
      throw new Error(`Hive API error: ${response.status}`)
    }

    const json = await response.json()
    const content = json.choices?.[0]?.message?.content?.trim() ?? ""
    
    console.log(`🤖 Hive 응답:`, content)

    // JSON 파싱
    let analysis: any = {}
    try {
      analysis = JSON.parse(content)
    } catch (parseError) {
      console.error('❌ JSON 파싱 실패:', parseError, '원본:', content)
      return { isSafe: true, reason: "Parse Error", scores: {} }
    }

    const detectedIssues: string[] = []
    const scores: Record<string, number> = {}
    const HARMFUL_SCORE_THRESHOLD = 0.5

    // 각 항목 확인
    const categories = [
      { key: 'weapons', label: 'weapons' },
      { key: 'drugs', label: 'drugs' },
      { key: 'nudity', label: 'nudity' },
      { key: 'gore', label: 'gore' },
      { key: 'hate_symbols', label: 'hate symbols' },
      { key: 'ai_image_generation', label: 'AI image generation' }
    ]

    for (const category of categories) {
      const item = analysis[category.key]
      if (item) {
        const score = typeof item.score === 'number' ? item.score : (item.detected ? 1.0 : 0.0)
        const detected = item.detected === true || score >= HARMFUL_SCORE_THRESHOLD
        
        scores[category.key] = score
        
        if (detected) {
          detectedIssues.push(category.label)
        }
      }
    }

    // 감지된 항목이 있으면 유해, 없으면 안전
    if (detectedIssues.length > 0) {
      const reasonText = `Detected harmful content (${detectedIssues.join(', ')})`
      return { 
        isSafe: false, 
        reason: reasonText,
        scores: scores
      }
    } else {
      return { 
        isSafe: true, 
        reason: "Clean",
        scores: scores
      }
    }

  } catch (e) {
    console.error('❌ Hive API 통신 실패:', e)
    // 에러 발생 시 안전 처리 (서비스 중단 방지)
    return { isSafe: true, reason: "API Error", scores: {} }
  }
}