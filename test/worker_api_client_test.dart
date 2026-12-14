import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_2/services/worker_api_client.dart';

class _HangingClient extends http.BaseClient {
  _HangingClient(this.abortObserved);

  final Completer<void> abortObserved;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final abortTrigger = (request as http.Abortable).abortTrigger!;
    abortTrigger.then((_) => abortObserved.complete());
    return Completer<http.StreamedResponse>().future;
  }
}

class _FailingClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    throw http.ClientException('Failed to fetch', request.url);
  }
}

void main() {
  test('API requests time out with a recoverable error', () async {
    final abortObserved = Completer<void>();
    final httpClient = _HangingClient(abortObserved);
    final client = WorkerApiClient(
      baseUrl: 'https://api.example.test',
      accessToken: () async => 'test-token',
      httpClient: httpClient,
      requestTimeout: const Duration(milliseconds: 10),
    );

    await expectLater(
      client.get<Object?>('/api/health', (data) => data),
      throwsA(
        isA<WorkerApiException>()
            .having((error) => error.code, 'code', 'REQUEST_TIMEOUT')
            .having((error) => error.statusCode, 'statusCode', 0),
      ),
    );
    await abortObserved.future.timeout(const Duration(seconds: 1));
    httpClient.close();
  });

  test('API requests map ClientException to NETWORK_UNREACHABLE', () async {
    final httpClient = _FailingClient();
    final client = WorkerApiClient(
      baseUrl: 'http://127.0.0.1:8787',
      accessToken: () async => 'test-token',
      httpClient: httpClient,
    );

    await expectLater(
      client.get<Object?>('/api/partner/my-links', (data) => data),
      throwsA(
        isA<WorkerApiException>()
            .having((error) => error.code, 'code', 'NETWORK_UNREACHABLE')
            .having((error) => error.statusCode, 'statusCode', 0),
      ),
    );
    httpClient.close();
  });
}
