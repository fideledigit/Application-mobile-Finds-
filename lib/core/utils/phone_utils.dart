/// Numéro de téléphone de contact (déclaration de perte).
///
/// Accepté :
/// - un numéro togolais à 8 chiffres (90 12 34 56) → enregistré en +228…
/// - un numéro international commençant par + ou 00 (8 à 15 chiffres).
/// Les espaces, points, tirets et parenthèses sont ignorés.
String _digits(String value) => value.replaceAll(RegExp(r'[\s.\-()]'), '');

/// Remet le numéro au format « +228XXXXXXXX » (ou +indicatif…).
String normalizePhone(String value) {
  var v = _digits(value.trim());
  if (v.isEmpty) return '';
  if (v.startsWith('00')) v = '+${v.substring(2)}';
  if (!v.startsWith('+') && v.length == 8) v = '+228$v';
  if (!v.startsWith('+') && v.length == 11 && v.startsWith('228')) {
    v = '+$v';
  }
  return v;
}

bool isValidPhone(String value) {
  final v = normalizePhone(value);
  if (v.startsWith('+228')) return RegExp(r'^\+228[279]\d{7}$').hasMatch(v);
  return RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(v);
}

String? validatePhone(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Veuillez saisir un numéro de téléphone';
  }
  if (!isValidPhone(value)) {
    return 'Numéro invalide (ex. : +228 90 12 34 56)';
  }
  return null;
}
