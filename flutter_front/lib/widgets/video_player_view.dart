// Conditional export so the SAME widget name compiles on every platform.
//
// - On the web, the browser's <video> element cannot carry a Bearer token, so
//   we fetch the JWT-protected stream ourselves and expose it as a blob: URL.
// - On mobile (Android/iOS), video_player can attach auth headers directly to
//   the network request, so we stream straight from the backend URL.
export 'video_player_view_mobile.dart'
    if (dart.library.html) 'video_player_view_web.dart';
