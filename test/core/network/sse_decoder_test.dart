import 'package:flutter_test/flutter_test.dart';
import 'package:rsc_mobile/core/network/sse_decoder.dart';

void main() {
  test('decodes a single event delivered in one chunk', () {
    final decoder = SseDecoder();
    final events = decoder.addChunk('data: {"latitude":6.5}\n\n');
    expect(events, ['{"latitude":6.5}']);
  });

  test('buffers an event split across two chunks', () {
    final decoder = SseDecoder();
    expect(decoder.addChunk('data: {"latitude":6.5'), isEmpty);
    final events = decoder.addChunk(',"longitude":3.3}\n\n');
    expect(events, ['{"latitude":6.5,"longitude":3.3}']);
  });

  test('decodes multiple events delivered in one chunk', () {
    final decoder = SseDecoder();
    final events = decoder.addChunk(
      'data: {"a":1}\n\ndata: {"a":2}\n\n',
    );
    expect(events, ['{"a":1}', '{"a":2}']);
  });

  test('ignores comment/keepalive lines', () {
    final decoder = SseDecoder();
    final events = decoder.addChunk(': keepalive\n\ndata: {"a":1}\n\n');
    expect(events, ['{"a":1}']);
  });

  test('ignores non-data fields such as event/id/retry', () {
    final decoder = SseDecoder();
    final events = decoder.addChunk(
      'event: message\nid: 42\nretry: 3000\ndata: {"a":1}\n\n',
    );
    expect(events, ['{"a":1}']);
  });

  test('joins multi-line data fields with a newline', () {
    final decoder = SseDecoder();
    final events = decoder.addChunk('data: line1\ndata: line2\n\n');
    expect(events, ['line1\nline2']);
  });

  test('normalizes CRLF line endings', () {
    final decoder = SseDecoder();
    final events = decoder.addChunk('data: {"a":1}\r\n\r\n');
    expect(events, ['{"a":1}']);
  });

  test('returns nothing for an event with no data field', () {
    final decoder = SseDecoder();
    final events = decoder.addChunk(': just a comment\n\n');
    expect(events, isEmpty);
  });
}
