/// Central configuration for the JabChay website.
///
/// The app ONLY talks to the REST API — it never connects to MongoDB
/// and contains no secrets (no Mongo URI, no JWT secret, no Telegram token).
library;

/// Base URL of the backend API.
///
/// * Local dev (Flutter Web) -> `http://localhost:7186/api`
/// * Deployed site           -> your backend's public URL
///
/// Override without editing code:
/// ```bash
/// flutter run -d chrome --dart-define=API_BASE_URL=https://jabchay-api.onrender.com/api
/// ```
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:7186/api',
);
