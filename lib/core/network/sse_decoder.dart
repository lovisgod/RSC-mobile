// Decodes a raw Server-Sent Events byte/text stream into the JSON `data:`
// payload of each complete event, buffering across chunk boundaries (a
// single JSON payload can arrive split across two network reads). The
// backend only ever sends default `message` events, so `event:`/`id:`/
// `retry:` fields and `:`-prefixed comment/keepalive lines are ignored.
class SseDecoder {
  final StringBuffer _buffer = StringBuffer();

  /// Returns the JSON payload string for each complete event found once
  /// [chunk] is appended to whatever was left over from previous calls.
  List<String> addChunk(String chunk) {
    _buffer.write(chunk.replaceAll('\r\n', '\n'));
    final text = _buffer.toString();
    final rawEvents = text.split('\n\n');
    if (rawEvents.length < 2) return const [];

    // The last split segment is either empty (the chunk ended exactly on an
    // event boundary) or an incomplete trailing event — keep it buffered.
    final complete = rawEvents.sublist(0, rawEvents.length - 1);
    _buffer
      ..clear()
      ..write(rawEvents.last);

    return [
      for (final raw in complete) ?_extractData(raw),
    ];
  }

  String? _extractData(String rawEvent) {
    final dataLines = <String>[];
    for (final line in rawEvent.split('\n')) {
      if (line.isEmpty || line.startsWith(':')) continue;
      if (line.startsWith('data:')) {
        dataLines.add(line.substring(5).trimLeft());
      }
    }
    return dataLines.isEmpty ? null : dataLines.join('\n');
  }
}
