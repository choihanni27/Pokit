import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

const kStepTitleStyle = TextStyle(
  fontSize: 26,
  fontWeight: FontWeight.w700,
  height: 1.4,
  color: AppColors.textPrimary,
);

/// 파란 메인 버튼 (onPressed가 null이면 회색 비활성)
class PokitButton extends StatelessWidget {
  const PokitButton({super.key, required this.text, required this.onPressed});
  final String text;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.disabledBg,
          disabledForegroundColor: AppColors.disabledText,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: Text(text),
      ),
    );
  }
}

/// 흰 배경 + 파란 글씨 버튼 (시작화면 '회원가입')
class PokitOutlineButton extends StatelessWidget {
  const PokitOutlineButton({
    super.key,
    required this.text,
    required this.onPressed,
  });
  final String text;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          backgroundColor: Colors.white,
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: Text(text),
      ),
    );
  }
}

/// 밑줄 입력창 (회원가입 공통)
class UnderlineField extends StatelessWidget {
  const UnderlineField({
    super.key,
    required this.controller,
    this.hint,
    this.label,
    this.alwaysShowLabel = false,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.readOnly = false,
    this.autofocus = false,
    this.prefixIcon,
    this.inputFormatters,
    this.maxLength,
  });

  final TextEditingController controller;
  final String? hint;
  final String? label;
  final bool alwaysShowLabel;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final bool readOnly;
  final bool autofocus;
  final Widget? prefixIcon;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    final filled = controller.text.isNotEmpty;
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onTap: onTap,
      readOnly: readOnly,
      autofocus: autofocus,
      inputFormatters: inputFormatters,
      maxLength: maxLength,
      cursorColor: AppColors.primary,
      style: const TextStyle(fontSize: 20, color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 20, color: AppColors.placeholder),
        labelText: label,
        labelStyle: const TextStyle(fontSize: 20, color: AppColors.placeholder),
        floatingLabelStyle: const TextStyle(
          fontSize: 20,
          color: AppColors.textSecondary,
        ),
        floatingLabelBehavior: alwaysShowLabel
            ? FloatingLabelBehavior.always
            : FloatingLabelBehavior.auto,
        counterText: '',
        isDense: true,
        contentPadding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
        prefixIcon: prefixIcon,
        prefixIconConstraints: const BoxConstraints(
          minWidth: 36,
          minHeight: 24,
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(
            color: filled ? AppColors.lineActive : AppColors.line,
            width: 2,
          ),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.lineActive, width: 2),
        ),
      ),
    );
  }
}

/// 입력창 아래 빨강/초록 안내 문구 (높이 고정이라 화면이 안 흔들림)
class FieldMessage extends StatelessWidget {
  const FieldMessage(this.text, {super.key, this.success = false});
  final String? text;
  final bool success;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: text == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(left: 8, top: 6),
              child: Text(
                text!,
                style: TextStyle(
                  fontSize: 13,
                  color: success ? AppColors.success : AppColors.error,
                ),
              ),
            ),
    );
  }
}

/// 회원가입 단계 공통 레이아웃: 제목 + 부제 + 내용 + 하단 버튼
class StepLayout extends StatelessWidget {
  const StepLayout({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    required this.buttonText,
    required this.onNext,
    this.titleGap = 28,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final String buttonText;
  final VoidCallback? onNext;
  final double titleGap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(), // 바깥 탭하면 키보드 내림
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: kStepTitleStyle),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            SizedBox(height: titleGap),
            Expanded(child: SingleChildScrollView(child: child)),
            const SizedBox(height: 12),
            PokitButton(text: buttonText, onPressed: onNext),
          ],
        ),
      ),
    );
  }
}

/// 관심 분야 칩
class PokitChip extends StatelessWidget {
  const PokitChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? Colors.white : AppColors.disabledBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.disabledBg,
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// 아이콘 + 제목 + 설명 선택 카드 (경험, 활동) 353 x 85
class SelectCard extends StatelessWidget {
  const SelectCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.iconAsset,
    required this.fallbackIcon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String iconAsset;
  final IconData fallbackIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 353,
        height: 85,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              height: 48,
              child: Image.asset(
                iconAsset,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stack) => Icon(
                  fallbackIcon,
                  size: 34,
                  color: AppColors.primary.withValues(alpha: 0.7),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 굵은 글씨 18
                  Transform.translate(
                    offset: const Offset(0, 6), // 숫자가 클수록 아래로
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),

                  const SizedBox(height: 4),
                  // 작은 글씨 14
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
