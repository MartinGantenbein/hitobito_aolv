# Rollen
Personen werden mittels _Rollen_ einer _Gruppe_ (**Verband**, **Verein**,
**Team** oder **Gruppierung**) zugeordnet. Die gewählte _Rolle_ definiert die
Berechtigungen der betreffenden Person und kann deren Sichtbarkeit für
Benutzende des Verbands, des Vereins oder darüber liegender Teams einschränken.
Unten werden sämtliche definierten Rollen im Detail beschrieben.

## Übersicht
Für die folgende Beschreibung der Rollen verwenden wir eine Struktur mit zwei
Vereinen, einigen Teams und Gruppierungen. Das Beispiel ist so gewählt, dass
für jede Rolle nachvollziehbar ist, welche Daten geschrieben und/oder gelesen
werden können.

[![Gruppen und Rollen](groups_roles.png)](https://adressen.aolv.ch/groups_roles.svg)

Ein Klick auf die obige Grafik öffnet die interaktive Variante. Hier kannst du
mit der Maus prüfen, welche Personen welche anderen Personen ändern oder sehen
können. Die Rolle Kassier:in ist nicht dargestellt, da sie keine zusätzlichen
Rechte zum Anzeigen oder Bearbeiten von Personen erteilt.

Verein B hat ein Mitglied mit Login, aber ohne Zwei-Faktor-Authentifizierung.
Dieses kann ausser sich selbst auch Personen im eigenen Haushalt sehen. Türkise
Punkte kennzeichnen zwei Mitglieder in Verein A und ein externes Mitglied in
Verein B im selben Haushalt; sie können sich gruppenübergreifend gegenseitig
lesen. Der violette Pfeil zeigt einen eingerichteten Elternzugang: Das Mitglied
kann das Profil des Kindes bearbeiten und es für Anlässe anmelden. Violette
Quadrate zeigen dasselbe Kind in Verein B, dessen Nachwuchsgruppe und dem Team
Vereinsreise.

## verfügbare Rollen
Alle Benutzenden haben Vollzugriff auf ihre eigenen Daten. Dies wird unten nicht
mehr explizit erwähnt.

### Administrator:in
* Berechtigungen: Vollzugriff auf alle Administrator:innen, Leitende und
  Mitglieder der eigenen und darunter liegenden Gruppen sowie auf externe
  Mitglieder der eigenen Gruppe inklusive Gruppierungen. Kann Teams und
  Gruppierungen sowie Mailing-Listen (Abos) erstellen.
* Anmeldung: Zwei-Faktor-Authentifizierung ist erforderlich.
* Verfügbarkeit: in den Gruppenarten "Verein" und "Team".

### Lokale:r Administrator:in
* Berechtigungen: Vollzugriff auf Personen der eigenen Gruppe inklusive 
  Gruppierungen. Kann Gruppierungen sowie Mailing-Listen (Abos) erstellen.
* Anmeldung: Zwei-Faktor-Authentifizierung ist erforderlich.
* Verfügbarkeit: nur in der Gruppe "Verband".

### Kassier:in
* Berechtigungen: Rechnung erstellen und bearbeiten. Mit dieser Rolle sind keine
  Zugriffsberechtigungen verknüpft, diese müssen gegebenenfalls zusätzlich mit
  weiteren Rollen erteilt werden.
* Anmeldung: Zwei-Faktor-Authentifizierung ist erforderlich.
* Verfügbarkeit: in den Gruppenarten "Verein" und "Team".

### Leitende
* Berechtigungen: Lesezugriff auf alle Administrator:innen, Leitende und
  Mitglieder der eigenen und darunter liegenden Gruppen sowie auf externe
  Mitglieder der eigenen Gruppe inklusive Gruppierungen.
* Anmeldung: Zwei-Faktor-Authentifizierung ist erforderlich.
* Verfügbarkeit: in allen Gruppenarten ausser "Gruppierung".

### Mitglied
* Berechtigungen
  * Ohne Login: kein Zugriff.
  * Mit Login: Lesezugriff auf Personen im eigenen Haushalt, auch ohne
    Zwei-Faktor-Authentifizierung.
  * Mit Login und Zwei-Faktor-Authentifizierung: Lesezugriff auf Personen
    der eigenen Gruppe.
* Verfügbarkeit: in allen Gruppenarten.

### externes Mitglied
* Berechtigungen: gleich wie _Mitglied_
* Verfügbarkeit: in den Gruppenarten "Team" und "Gruppierung"
* Sichtbarkeit: Sichtbar für Mitglieder derselben Gruppe, Mitglieder und externe
  Mitglieder im selben Haushalt sowie für Leitende und Administrator:innen des
  direkt darüber liegenden Vereins oder Teams.
  
  Beispiele:
  * vereinsexterne J+S-Coaches, die Mitglieder der Nachwuchsgruppe sein sollten,
    um bei Mailings an diese Gruppe berücksichtigt zu werden.
  * Inserent:innen im Vereinsorgan, die ein Belegexemplar erhalten und beim
    Etikettendruck nicht vergessen werden dürfen und somit dem Team
    _Heftversand_ zugeordnet werden sollten.
