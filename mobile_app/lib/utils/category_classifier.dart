import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:flutter/foundation.dart';

/// 분석 결과를 담을 클래스
class AnalysisResult {
  final String? category;
  final bool isProhibited;
  final String? warningMessage;

  AnalysisResult({
    this.category,
    this.isProhibited = false,
    this.warningMessage,
  });
}

class CategoryClassifier {
  final ImageLabeler _imageLabeler = ImageLabeler(
    options: ImageLabelerOptions(),
  );

  // 1. [데이터] 금지 품목 정의 (키워드 리스트 : 경고 메시지)(ML Kit으로는 분석 불가)
  static final Map<String, List<String>> _prohibitedKeywords = {
    '주류(술)는 중고거래 금지 품목입니다.': ['alcohol', 'beer', 'wine', 'whiskey', 'liquor', 'cocktail', 'soju'],
    '담배 및 전자담배는 거래 금지 품목입니다.': ['tobacco', 'cigarette', 'smoke', 'vape', 'cigar'],
    '무기류는 거래할 수 없습니다.': ['gun', 'weapon', 'pistol',  'sword'],
  };

  // 2. [데이터] 카테고리 매핑 정의 (카테고리명 : 키워드 리스트)
  static final Map<String, List<String>> _categoryKeywords = {
    '디지털기기': ['computer', 'laptop', 'monitor', 'phone', 'smartphone', 'camera', 'keyboard', 'mouse', 'tablet'],
    '생활가전': ['refrigerator', 'microwave', 'oven', 'washing machine', 'fan', 'heater', 'vacuum'],
    '가구/인테리어': ['chair', 'table', 'sofa', 'couch', 'bed', 'desk', 'lamp', 'shelf', 'furniture'],
    '생활/주방': [],
    '유아동': ['toy', 'doll', 'lego', 'teddy bear', 'baby'],
    '여성의류': [],
    '남성의류': [],
    '신발/가방/잡화': [],
    '뷰티/미용': [],
    '스포츠/레저': ['bicycle', 'bike', 'ball', 'racket', 'gym', 'fitness'],
    '취미/게임/음반': ['guitar', 'piano', 'instrument', 'game', 'console'],
    '도서': ['book', 'novel', 'magazine', 'textbook', 'paper'],
    '티켓/교환권': [],
    '가공식품': [],
    '반려동물용품': [],
    '식물': [],
  };

  Future<AnalysisResult> analyzeImage(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    
    try {
      final List<ImageLabel> labels = await _imageLabeler.processImage(inputImage);

      // 라벨링 결과 로그 (디버깅용)
      for (var l in labels) {
        debugPrint('AI 인식: ${l.label} (${(l.confidence * 100).toStringAsFixed(1)}%)');
      }

      for (ImageLabel label in labels) {
        final text = label.label.toLowerCase();
        if (label.confidence < 0.5) continue; // 신뢰도 50% 미만 무시

        // 3. [로직 1] 금지 품목 검사 (Map 순회)
        for (var entry in _prohibitedKeywords.entries) {
          final message = entry.key;
          final keywords = entry.value;
          
          // 키워드 중 하나라도 포함되면 경고 메시지
          if (keywords.any((k) => text.contains(k))) {
            return AnalysisResult(isProhibited: true, warningMessage: message);
          }
        }

        // 4. [로직 2] 카테고리 추천 검사 (Map 순회)
        for (var entry in _categoryKeywords.entries) {
          final categoryName = entry.key;
          final keywords = entry.value;

          if (keywords.any((k) => text.contains(k))) {
            return AnalysisResult(category: categoryName);
          }
        }
      }
      
      return AnalysisResult(category: '기타 중고물품'); // 매칭 실패
      
    } catch (e) {
      debugPrint('AI 분석 에러: $e');
      return AnalysisResult(category: '기타 중고물품');
    }
  }
  
  void dispose() {
    _imageLabeler.close();
  }
}