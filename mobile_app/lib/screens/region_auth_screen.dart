import 'package:flutter/material.dart';
import '../services/location_service.dart';
import '../constants/app_colors.dart';
import '../widgets/terms_agreement_checkbox.dart';
import 'main_screen.dart';

class RegionAuthScreen extends StatefulWidget {
  const RegionAuthScreen({super.key});

  @override
  State<RegionAuthScreen> createState() => _RegionAuthScreenState();
}

class _RegionAuthScreenState extends State<RegionAuthScreen> {
  final LocationService _locationService = LocationService();
  bool _isLoading = false;
  bool _isTermsAgreed = false;

  Future<void> _handleRegionAuth() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _locationService.updateCurrentLocation();
      
      if (!mounted) return;
      
      // 성공 시 MainScreen으로 이동 (replace)
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const MainScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      
      // 실패 시 SnackBar로 에러 메시지 표시
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('동네 인증 실패: ${e.toString()}'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('동네 인증'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.location_on,
                size: 80,
                color: AppColors.primary,
              ),
              const SizedBox(height: 24),
              const Text(
                '동네 인증이 필요합니다',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '현재 위치를 기반으로\n동네를 인증해주세요',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.textSub,
                ),
              ),
              const SizedBox(height: 48),
              TermsAgreementCheckbox(
                value: _isTermsAgreed,
                onChanged: (value) {
                  setState(() {
                    _isTermsAgreed = value ?? false;
                  });
                },
                termsType: TermsType.location,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: (_isLoading || !_isTermsAgreed) ? null : _handleRegionAuth,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textLight,
                  disabledBackgroundColor: AppColors.line,
                  disabledForegroundColor: AppColors.textSub,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 48,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(AppColors.textLight),
                        ),
                      )
                    : const Text(
                        '내 동네 인증하기',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

