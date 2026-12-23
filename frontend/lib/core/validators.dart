/// Delivery validation rules — shared by the Checkout and Profile screens.
///
/// The FastAPI backend re-validates the exact same rules with Pydantic:
/// phone = required, 8-15 digits (spaces, + and - allowed);
/// address = required, minimum 10 characters.
library;

String? phoneValidator(String value) {
  final v = value.trim();
  if (v.isEmpty) return 'Phone number is required.';
  final digits = v.replaceAll(RegExp(r'[\s+-]'), '');
  final allowedChars = RegExp(r'^[\d\s+-]+$').hasMatch(v);
  if (!allowedChars || digits.length < 8 || digits.length > 15) {
    return 'Enter a valid phone number (8-15 digits).';
  }
  return null;
}

String? addressValidator(String value) {
  final v = value.trim();
  if (v.isEmpty) return 'Delivery address is required.';
  if (v.length < 10) return 'Address must be at least 10 characters.';
  return null;
}
