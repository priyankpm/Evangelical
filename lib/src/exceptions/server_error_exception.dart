class ServerErrorException implements Exception {
  final String message;
  final int statusCode;

  ServerErrorException({
    required this.message,
    required this.statusCode,
  });

  @override
  String toString() => 'ServerErrorException: $message (Status: $statusCode)';
}
