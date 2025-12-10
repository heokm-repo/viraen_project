import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../widgets/terms_agreement_checkbox.dart';
import '../constants/app_colors.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _authService = AuthService();
  bool _isTermsAgreed = false;

  Future<void> _handleGoogleLogin() async {
    // AuthService를 사용하여 Google 로그인 호출
    await _authService.signInWithGoogle();
    // 별도의 화면 이동 코드는 필요 없습니다.
    // main.dart의 AuthGate가 로그인을 감지하면 알아서 이동시켜줍니다.
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('로그인')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              const Icon(
                Icons.shopping_bag_outlined,
                size: 80,
                color: AppColors.primary,
              ),
              const SizedBox(height: 24),
              const Text(
                'viraen',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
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
                termsType: TermsType.privacy,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isTermsAgreed ? _handleGoogleLogin : null,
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
                child: const Text(
                  'Google로 로그인',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
