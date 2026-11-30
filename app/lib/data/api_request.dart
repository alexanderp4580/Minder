/// Sends one request to the Minder server and returns the decoded JSON.
typedef ApiRequest = Future<dynamic> Function(
  String method,
  String path, {
  Object? body,
});
