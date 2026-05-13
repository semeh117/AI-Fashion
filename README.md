# AI Fashion Advisor (Flutter + Riverpod)

Mini-projet Flutter qui respecte la grille demandee:
- Gestion d'etat: Riverpod
- Architecture: `core / features / models / widgets`
- API + Data: IA (Gemini API) + Meteo (Open-Meteo)
- Persistance locale: `SharedPreferences`
- Auth locale: inscription/connexion via formulaire
- Visualisation: graphiques `fl_chart`

## 1) Idee fonctionnelle
L'utilisateur prend en photo ses vetements (garde-robe), puis l'application propose des outfits quotidiens selon:
- la meteo actuelle
- le style de l'utilisateur
- l'occasion choisie

## 2) APIs integrees

### IA Fashion Advisor (free tier)
- Provider: **Google Gemini API** (Google AI Studio)
- Mode: Vision + prompt structure JSON
- Endpoint: `POST https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=YOUR_KEY`

### Recherche API Fashion dediee
- API analysee: **Veedrobe Outfit Recommendation API** (fashion-specific).
- Constat: endpoint dedie outfit + schema fashion, mais cle API a demander par email et recommandation backend pour securite.
- Decision projet: Gemini API est integree comme moteur principal pour garantir un flux gratuit, stable et testable en mini-projet.

Exemple de requete (simplifiee):
```json
{
  "contents": [
    {
      "role": "user",
      "parts": [
        {"text": "You are an expert fashion advisor... return strict JSON"},
        {"inline_data": {"mime_type": "image/jpeg", "data": "<base64>"}}
      ]
    }
  ],
  "generationConfig": {
    "temperature": 0.45,
    "responseMimeType": "application/json"
  }
}
```

Exemple de reponse attendue:
```json
{
  "summary": "Looks adapted to mild weather and smart-casual style",
  "outfits": [
    {
      "title": "Office Smart Casual",
      "reason": "Balanced silhouette for a work day",
      "colorHarmony": "Neutral base + one accent",
      "styleTips": "Add a light accessory",
      "confidence": 0.86,
      "itemIds": ["item-1", "item-3", "item-8"],
      "context": "work"
    }
  ]
}
```

### Meteo (gratuite)
- Provider: **Open-Meteo**
- Geocoding: `https://geocoding-api.open-meteo.com/v1/search`
- Forecast actuel: `https://api.open-meteo.com/v1/forecast`

## 3) Architecture du code
```text
lib/
  app.dart
  main.dart
  core/
    constants/
    errors/
    network/
    providers/
    theme/
    widgets/
  features/
    auth/
    home/
    wardrobe/
    settings/
    advisor/
    analytics/
  models/
```

## 4) Fonctionnalites implementees
- Auth locale (signup/login/logout)
- Garde-robe: ajout photo camera/galerie, metadonnees vetement, suppression
- Analyse image vetement: pre-remplissage automatique (nom, categorie, couleurs, tissu, etc.) puis edition manuelle avant sauvegarde
- Parametres utilisateur: ville, style, occasion, body type, langue, Gemini API key
- Generation outfits quotidienne (IA + meteo)
- Gestion erreurs reseau/timeout + fallback local (offline-safe)
- Historique persiste des suggestions
- Dashboard analytics avec graphiques
- UI responsive (mobile + large screens), feedback loading/snackbar

## 5) Mapping grille d'evaluation
- **Architecture /4**: Riverpod, separation UI/logique, dossiers clairs
- **UI/UX /4**: Material 3, responsive, loading + erreurs, transitions
- **Data & API /6**: API IA + API meteo + JSON + persistance locale + charts
- **Demo & maitrise /6**: README detaille + structure claire pour demonstration

## 6) Setup (a executer localement)
> Tu m'as demande de ne pas executer `flutter`/`dart` ici, donc lance ces commandes chez toi.

```bash
flutter pub get
flutter run
```

Tests:
```bash
flutter test
```

## 7) Utilisation rapide
1. Ouvrir app -> creer compte.
2. Aller dans **Settings** et regler ville/style/body type. La **Gemini API key est optionnelle**.
3. Ajouter des vetements dans **Wardrobe** (minimum 3 photos). Les champs peuvent etre pre-remplis automatiquement, puis modifies.
4. Aller dans **Advisor** -> "Generer mes outfits".
5. Voir les stats dans **Analytics**.

## 8) Notes techniques
- Sans internet ou sans API key, l'app ne crash pas: fallback local actif.
- Mode gratuit disponible sans API key (moteur local + fallback).
- Les donnees utilisateur, garde-robe, preferences et historique sont stockees localement.
- Les photos restent locales sur l'appareil (pas d'upload permanent par defaut).
