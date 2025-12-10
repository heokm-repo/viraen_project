import 'dart:convert';
import 'package:flutter/foundation.dart'; // debugPrint용
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class LocationService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // .env에서 키 가져오기
  String get _naverClientId => dotenv.env['NAVER_CLIENT_ID'] ?? '';
  String get _naverClientSecret => dotenv.env['NAVER_CLIENT_SECRET'] ?? '';

  /// [메인 함수] 현재 위치를 찾아서 DB에 업데이트하는 통합 로직
  Future<void> updateCurrentLocation() async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('로그인이 필요합니다.');

    try {
      /*               error case               */
      // 1. GPS 좌표 가져오기
      final position = await _getCurrentLocation();
      debugPrint('📍 GPS 좌표 획득: ${position.latitude}, ${position.longitude}');

      // 2. 네이버 API로 행정동 주소 변환
      final addressData = await _getAddressFromNaver(position.latitude, position.longitude);
      if (addressData.isEmpty) throw Exception('주소 정보를 가져오지 못했습니다.');

      final String regionId = addressData['region_id']; // 행정동 코드
      final String fullAddress = addressData['full_address']; // 전체 주소
      final String eupMyeonDong = addressData['eup_myeon_dong']; // 동 이름

      // 3. Supabase 'regions' 테이블에 정보 캐싱 (RPC 호출)
      // upsert_region 함수는 DB에 미리 만들어둬야 합니다.
      await _supabase.rpc('upsert_region', params: {
        'p_region_id': regionId,
        'p_si_do': addressData['si_do'],
        'p_si_gun_gu': addressData['si_gun_gu'],
        'p_eup_myeon_dong': eupMyeonDong,
        'p_full_name': fullAddress,
        'p_lat': position.latitude,
        'p_long': position.longitude,
      });


      /*               fake data               */
      // const double fakeLat = 37.5005;
      // const double fakeLong = 127.0365;
      // const String regionId = '1168064000'; // 역삼1동 행정동 코드
      // const String fullAddress = '서울특별시 강남구 역삼1동';
      // const String eupMyeonDong = '역삼1동';
      // const String siDo = '서울특별시';
      // const String siGunGu = '강남구';

      // await _supabase.rpc('upsert_region', params: {
      //   'p_region_id': regionId,
      //   'p_si_do': siDo,
      //   'p_si_gun_gu': siGunGu,
      //   'p_eup_myeon_dong': eupMyeonDong,
      //   'p_full_name': fullAddress,
      //   'p_lat': fakeLat,
      //   'p_long': fakeLong,
      // });

      // 4. 유저의 활동 지역(user_regions)으로 등록 및 활성화
      await _registerUserRegion(user.id, regionId);

      debugPrint('✅ 위치 업데이트 완료: $fullAddress ($regionId)');

    } catch (e) {
      debugPrint('❌ 위치 업데이트 실패: $e');
      rethrow; // UI에서 에러 메시지를 띄울 수 있게 예외를 던짐
    }
  }

  /// [내부 함수 1] GPS 권한 확인 및 좌표 획득
  // ignore: unused_element
  Future<Position> _getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // GPS 켜져 있는지 확인
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('위치 서비스(GPS)가 꺼져있습니다.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('위치 권한이 거부되었습니다.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('위치 권한이 영구적으로 거부되었습니다. 설정에서 허용해주세요.');
    }

    // 현재 위치 반환 (정확도 높음)
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  /// [내부 함수 2] 네이버 Reverse Geocoding API 호출
  // ignore: unused_element
  Future<Map<String, dynamic>> _getAddressFromNaver(double lat, double long) async {
    if (_naverClientId.isEmpty || _naverClientSecret.isEmpty) {
      throw Exception('네이버 API 키가 .env 파일에 설정되지 않았습니다.');
    } 

    // 1. 문서에 적힌 도메인 + 끝에 '/gc' 추가 (이게 핵심)
    // maps.apigw.ntruss.com 도메인 사용
    const String baseUrl = "https://maps.apigw.ntruss.com/map-reversegeocode/v2/gc";

    // 2. 파라미터 설정
    final String query = "?coords=$long,$lat&orders=admcode,addr&output=json";

    // 3. 요청
    try {
      final response = await http.get(
        Uri.parse(baseUrl + query),
        headers: {
          "X-NCP-APIGW-API-KEY-ID": _naverClientId,
          "X-NCP-APIGW-API-KEY": _naverClientSecret,
        },
      );

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        final status = jsonResponse['status']['code'];

        if (status == 0) {
          final results = jsonResponse['results'] as List;
          if (results.isNotEmpty) {
            final region = results[0]['region'];
            
            // area1: 시/도, area2: 시/군/구, area3: 읍/면/동
            final siDo = region['area1']['name'] as String;
            final siGunGu = region['area2']['name'] as String;
            final eupMyeonDong = region['area3']['name'] as String;
            
            // 행정동 코드 (id)
            final code = jsonResponse['results'][0]['code']['id'] as String;

            return {
              'region_id': code,
              'si_do': siDo,
              'si_gun_gu': siGunGu,
              'eup_myeon_dong': eupMyeonDong,
              'full_address': '$siDo $siGunGu $eupMyeonDong',
            };
          }
        }
      }
      debugPrint('네이버 API 응답 오류: ${response.body}');
      return {};
    } catch (e) {
      debugPrint('네이버 API 통신 실패: $e');
      return {};
    }
  }

  /// [내부 함수 3] 유저 지역 등록 및 활성화 로직
  Future<void> _registerUserRegion(String userId, String regionId) async {
    // 1. 이미 등록된 지역인지 확인
    final existing = await _supabase.from('user_regions')
        .select()
        .eq('user_id', userId)
        .eq('region_id', regionId)
        .maybeSingle();

    if (existing != null) {
      // 이미 등록된 동네라면 -> 인증 시간만 갱신
      await _supabase.from('user_regions')
          .update({'auth_date': DateTime.now().toIso8601String()})
          .eq('id', existing['id']);
    } else {
      // 새로운 동네라면 -> 추가 (최대 2개 제한 로직은 추후 추가 가능)
      await _supabase.from('user_regions').insert({
        'user_id': userId,
        'region_id': regionId,
      });
    }

    // 2. Users 테이블의 active_region_id를 현재 동네로 변경 (홈 화면 필터링용)
    await _supabase.from('users').update({
      'active_region_id': regionId
    }).eq('id', userId);
  }
}