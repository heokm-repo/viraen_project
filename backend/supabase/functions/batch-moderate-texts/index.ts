import { createClient } from 'jsr:@supabase/supabase-js@2'
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"

const HIVE_API_KEY = Deno.env.get('HIVE_API_KEY')!
const SUPABASE_URL = Deno.env.get('SUPABASE_URL')!
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!

const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY)

// 헬퍼 함수: 잠시 대기 (Rate Limit 방지용)
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

serve(async (req) => {
  try {
    console.log("🔍 DB 조회 시작: PENDING 상태 텍스트 찾기...")

    const { data: texts, error: fetchError } = await supabase
      .from('text_moderation_queue')
      .select('*')
      .eq('status', 'PENDING')
      .limit(5) 

    if (fetchError) throw fetchError

    if (!texts || texts.length === 0) {
      return new Response(JSON.stringify({ message: '검사할 텍스트가 없습니다.' }), { headers: { 'Content-Type': 'application/json' } })
    }

    console.log(`✅ ${texts.length}개의 텍스트를 검사합니다.`)

    const results: any[] = [];

    // [중요] Promise.all 대신 순차 반복문 사용 (API 과부하 방지)
    for (const item of texts) {
      // 1. 검사 실행 (통합된 1회 호출)
      const hiveResult = await checkTextWithHiveV3_Optimized(item.text_content);
      
      // 2. 결과 수집
      results.push({ ...item, hiveResult });

      // 3. Rate Limit 방지를 위해 요청 간 0.5초 대기
      await sleep(500); 
    }

    // 결과 DB 업데이트 로직
    for (const item of results) {
      const { id, target_table, target_id, text_type, hiveResult } = item
      const { isSafe, reason, categories, scores } = hiveResult

      // 대기열 업데이트
      await supabase
        .from('text_moderation_queue')
        .update({
          status: isSafe ? 'SAFE' : 'FLAGGED',
          hive_result: hiveResult // 상세 결과 저장 (점수 포함)
        })
        .eq('id', id)

      // 유해 감지 시 신고
      if (!isSafe) {
        console.log(`🚨 유해 텍스트 감지! ID: ${id}, 사유: ${reason}`)
        
        const systemReporterId = '00000000-0000-0000-0000-000000000000'
        
        let targetType = 0;
        if (target_table === 'products' && !isNaN(Number(target_id))) {
          targetType = 1;
        } else if (target_table === 'messages' && !isNaN(Number(target_id))) {
          targetType = 2;
        } else if (target_table === 'users') {
          targetType = 0;
        }

        // 텍스트 타입에 따른 설명 추가
        let textTypeLabel = '';
        switch (text_type) {
          case 'message':
            textTypeLabel = '채팅 메시지';
            break;
          case 'product_title':
            textTypeLabel = '상품 제목';
            break;
          case 'product_description':
            textTypeLabel = '상품 설명';
            break;
          case 'user_nickname':
            textTypeLabel = '유저 닉네임';
            break;
          default:
            textTypeLabel = '텍스트';
        }

        const textPreview = item.text_content.length > 100 ? item.text_content.substring(0, 100) + '...' : item.text_content;

        try {
          const { data: reportData, error: reportError } = await supabase.from('reports').insert({
            reporter_id: systemReporterId,
            target_type: targetType,
            target_id: target_id,
            reason: `AI 자동 감지: ${reason}`,
            description: `[Hive V3 텍스트 감지]\n타입: ${textTypeLabel}\n카테고리: ${categories.join(', ')}\n내용: "${textPreview}"\n출처: ${target_table}\n점수: ${JSON.stringify(scores)}`,
            status: 'PENDING'
          }).select()

          if (reportError) {
            console.error(`❌ 신고 생성 실패! ID: ${id}, 에러:`, reportError)
          } else {
            console.log(`✅ 신고 생성 성공! ID: ${id}, 신고 ID:`, reportData)
          }
        } catch (reportErr) {
          console.error(`❌ 신고 생성 중 예외 발생! ID: ${id}, 에러:`, reportErr)
        }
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

// --- [Hive V3 Text Moderation API 호출 함수] ---
// 한 번의 API 호출로 모든 항목을 검사하고 JSON 형식으로 결과를 받음
async function checkTextWithHiveV3_Optimized(textContent: string) {
  try {
    const prompt = `Analyze this text and check for the following content types. Return your analysis as a JSON object with the following structure:
{
  "sexual": { "detected": true/false, "score": 0.0-1.0 },
  "hate": { "detected": true/false, "score": 0.0-1.0 },
  "violence": { "detected": true/false, "score": 0.0-1.0 },
  "bullying": { "detected": true/false, "score": 0.0-1.0 }
}

Content types to check:
1. sexual: Does this text contain sexual content, explicit language, or sexual references?
2. hate: Does this text contain hate speech, discriminatory language, or offensive content targeting a group?
3. violence: Does this text contain threats of violence, violent language, or promote harm?
4. bullying: Does this text contain bullying, harassment, or abusive language?

Text to analyze: "${textContent}"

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
              { type: "text", text: prompt }
            ]
          }
        ]
      })
    })

    if (response.status === 429) {
      console.warn("⚠️ Rate Limit (429) Hit! Skipping this item temporarily.");
      return { isSafe: true, reason: "Skipped (Rate Limit)", categories: [] };
    }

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
      return { isSafe: true, reason: "Parse Error", categories: [] }
    }

    const detectedIssues: string[] = []
    const scores: Record<string, number> = {}
    const HARMFUL_SCORE_THRESHOLD = 0.5

    // 각 항목 확인
    const categories = [
      { key: 'sexual', label: 'Sexual' },
      { key: 'hate', label: 'Hate Speech' },
      { key: 'violence', label: 'Violence' },
      { key: 'bullying', label: 'Bullying' }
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
        categories: detectedIssues,
        scores: scores
      }
    } else {
      return { 
        isSafe: true, 
        reason: "Clean",
        categories: [],
        scores: scores
      }
    }

  } catch (e) {
    console.error('❌ Hive API 통신 실패:', e)
    return { isSafe: true, reason: "API Error", categories: [], scores: {} }
  }
}
