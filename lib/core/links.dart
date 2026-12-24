/// Construit un lien partageable vers une page de l'app.
/// (Flutter web utilise par défaut les adresses de type /#/chemin.)
String appLink(String path) => '${Uri.base.origin}/#$path';
