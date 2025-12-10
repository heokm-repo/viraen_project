import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/gestures.dart';
import '../utils/constants.dart';
import '../constants/app_colors.dart';

enum TermsType {
  privacy, // 개인정보 처리방침만
  location, // 위치기반 서비스 이용약관만
}

class TermsAgreementCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool?> onChanged;
  final TermsType termsType;

  const TermsAgreementCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.termsType,
  });

  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    String termsText;
    String termsUrl;
    
    if (termsType == TermsType.privacy) {
      termsText = '개인정보 처리방침';
      termsUrl = AppUrls.privacyPolicy;
    } else {
      termsText = '위치기반 서비스 이용약관';
      termsUrl = AppUrls.locationTerms;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: value,
          onChanged: onChanged,
          activeColor: AppColors.primary,
          checkColor: AppColors.textLight,
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => onChanged(!value),
            child: RichText(
              text: TextSpan(
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textMain,
                ),
                children: [
                  TextSpan(
                    text: termsText,
                    style: TextStyle(
                      color: AppColors.primary,
                      decoration: TextDecoration.underline,
                    ),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => _launchUrl(termsUrl),
                  ),
                  const TextSpan(text: '에 동의합니다'),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

