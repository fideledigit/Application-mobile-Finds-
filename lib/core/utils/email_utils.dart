/// Validation du format des adresses e-mail (connexion, inscription,
/// mot de passe oublié).
///
/// Règles :
/// - une partie avant le « @ » faite de lettres, chiffres et . _ % + -,
///   sans point au début, à la fin ni deux points qui se suivent ;
/// - un domaine fait de parties séparées par des points (lettres, chiffres,
///   tirets, jamais en début/fin de partie) ;
/// - une extension finale de 2 lettres minimum (.com, .tg, .fr…) ;
/// - aucun espace, 254 caractères maximum.
final RegExp _emailRegex = RegExp(
  r'^[A-Za-z0-9_%+\-]+(\.[A-Za-z0-9_%+\-]+)*'
  r'@([A-Za-z0-9]([A-Za-z0-9\-]{0,61}[A-Za-z0-9])?\.)+'
  r'[A-Za-z]{2,24}$',
);

bool isValidEmail(String value) {
  final email = value.trim();
  return email.length <= 254 && _emailRegex.hasMatch(email);
}

/// Validateur prêt à brancher sur un `TextFormField`.
String? validateEmail(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Veuillez saisir votre adresse e-mail';
  }
  if (!isValidEmail(value)) {
    return 'Adresse e-mail invalide (ex. : nom@gmail.com)';
  }
  return null;
}
