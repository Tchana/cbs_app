/// Lets the toolbar drive the page shown in a `DocumentFrame`.
class DocumentFrameController {
  /// Set by the frame once it exists.
  void Function(Map<String, Object> command)? sender;

  void send(String command, [Object? value]) =>
      sender?.call({'cmd': command, if (value != null) 'value': value});
}
