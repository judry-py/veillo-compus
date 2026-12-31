// Normalise un texte pour la recherche : minuscules et sans accents
// ("Sécurité" et "securite" donnent le même résultat).
String normalize(String s) {
  const from = 'àâäçéèêëîïôöùûüÿñ';
  const to = 'aaaceeeeiioouuuyn';
  var out = s.toLowerCase().replaceAll('œ', 'oe').replaceAll('æ', 'ae');
  for (var i = 0; i < from.length; i++) {
    out = out.replaceAll(from[i], to[i]);
  }
  return out;
}
