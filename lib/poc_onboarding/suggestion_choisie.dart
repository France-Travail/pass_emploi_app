/// POC : la suggestion choisie sur « C'est prêt » (« Par laquelle tu commences ? »). L'accueil déplie son objectif,
/// la fait défiler à l'écran et l'entoure, une seule fois : l'objectif qui la contient la reprend.
abstract final class PocSuggestionChoisie {
  static String? _actionId;

  static void choisir(String? actionId) => _actionId = actionId;

  /// Rend la suggestion choisie si elle fait partie de [actionIds], et l'oublie : elle n'est mise en avant qu'une fois.
  static String? reprendreSiPresente(Iterable<String> actionIds) {
    final id = _actionId;
    if (id == null || !actionIds.contains(id)) return null;
    _actionId = null;
    return id;
  }
}
