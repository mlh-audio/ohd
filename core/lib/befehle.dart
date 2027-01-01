/// Befehle, Kommandozeile und MCP-Server (mit Dateizugriff, nur Desktop).
library;

export 'src/io/ablage.dart' show datenOrdner, treiberdb, aendereFavoriten, ladeFavoriten, ladeTreiberauswahl, speichereTreiberauswahl, ladeEntwurf, speichereEntwurf;
export 'src/io/ausgabesprache.dart' show ausgabesprachen, setzeAusgabesprache;
export 'src/io/befehle.dart' show ausfuehren, befehlsvertrag;
export 'src/io/cli.dart' show kommandozeile;
export 'src/io/mcp.dart' show mcpServer;
export 'src/io/varianten.dart';
