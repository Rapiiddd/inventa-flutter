import 'package:flutter/material.dart';

class InventaColors {
  static const background = Color(0xFFF8F9FD);
  static const primary = Color(0xFF07549F);
  static const field = Color(0xFFF0F2FF);
  static const tint = Color(0xFFDCE7FF);
  static const textDark = Color(0xFF202431);
  static const textBody = Color(0xFF414654);
  static const textMuted = Color(0xFF656978);
  static const hint = Color(0xFF858A9B);
  static const icon = Color(0xFF4F5668);
  static const border = Color(0xFFF0F1F7);
  static const success = Color(0xFF08745A);
  static const error = Color(0xFFD94841);
  static const errorDark = Color(0xFFC62828);
  static const errorBg = Color(0xFFFDE4E4);
  static const orangeStart = Color(0xFFE58A00);
  static const orangeEnd = Color(0xFFEF520A);
}

bool isValidEmail(String value) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim());

bool isPolinesEmail(String value) {
  final email = value.trim().toLowerCase();
  return isValidEmail(email) && email.endsWith('@polines.ac.id');
}

bool isMhsPolinesEmail(String value) {
  final email = value.trim().toLowerCase();
  return isValidEmail(email) && email.endsWith('@mhs.polines.ac.id');
}

/// hanafi.vega@polines.ac.id -> h***@polines.ac.id
String maskEmail(String email) {
  final at = email.indexOf('@');
  if (at < 1) return email;
  return '${email[0]}***${email.substring(at)}';
}

PreferredSizeWidget inventaAppBar(
  BuildContext context, {
  required String title,
  bool centerTitle = true,
}) {
  return AppBar(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: centerTitle,
    shape: const Border(bottom: BorderSide(color: InventaColors.border)),
    leading: IconButton(
      tooltip: 'Kembali',
      color: InventaColors.textDark,
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: () => Navigator.maybePop(context),
    ),
    title: Text(
      title,
      style: const TextStyle(
        color: InventaColors.textDark,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// Body standar: SafeArea + scroll + lebar maksimum 470.
class InventaPageBody extends StatelessWidget {
  const InventaPageBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 470),
            child: child,
          ),
        ),
      ),
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(
    this.text, {
    super.key,
    this.isRequired = false,
    this.asteriskAtEnd = false,
  });

  final String text;
  final bool isRequired;
  final bool asteriskAtEnd;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      style: const TextStyle(
        color: InventaColors.textDark,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    );
    if (!isRequired) return label;

    const star = Text(
      '*',
      style: TextStyle(
        color: InventaColors.error,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    );

    if (asteriskAtEnd) {
      return Row(children: [Expanded(child: label), star]);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [label, const SizedBox(width: 3), star],
    );
  }
}

InputDecoration inventaInputDecoration({
  required String hintText,
  IconData? prefixIcon,
  Widget? prefix,
  Widget? suffixIcon,
  Color fillColor = InventaColors.field,
  Color? borderColor,
}) {
  OutlineInputBorder outline(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: color, width: width),
      );

  final idle = borderColor ?? Colors.transparent;

  return InputDecoration(
    hintText: hintText,
    hintStyle: const TextStyle(
      color: InventaColors.hint,
      fontSize: 14,
      fontWeight: FontWeight.w400,
    ),
    prefixIcon: prefix ??
        (prefixIcon == null
            ? null
            : Icon(prefixIcon, color: InventaColors.icon, size: 23)),
    prefixIconConstraints: prefix != null
        ? const BoxConstraints(minWidth: 0, minHeight: 0)
        : null,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: fillColor,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    border: outline(idle),
    enabledBorder: outline(idle),
    focusedBorder: outline(const Color(0xFF2C75B9), 1.3),
    errorBorder: outline(InventaColors.error),
    focusedErrorBorder: outline(InventaColors.error, 1.3),
  );
}

class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.trailingIcon,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [InventaColors.orangeStart, InventaColors.orangeEnd],
          ),
          borderRadius: BorderRadius.circular(15),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22D96808),
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          child: isLoading
              ? const SizedBox(
                  width: 23,
                  height: 23,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (leadingIcon != null) ...[
                      Icon(leadingIcon, size: 22),
                      const SizedBox(width: 10),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (trailingIcon != null) ...[
                      const SizedBox(width: 10),
                      Icon(trailingIcon, size: 22),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

class TintedButton extends StatelessWidget {
  const TintedButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: InventaColors.tint,
        foregroundColor: const Color(0xFF183658),
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    );
  }
}