import 'package:book_shelved/core/api/api_problem.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads what the server says', () {
    expect(
      ApiProblem.fromResponse(
        403,
        '{"type":"entitlements/required","title":"Forbidden","status":403,'
        '"detail":"This needs the lifetime purchase.","requestId":"r1"}',
      ),
      const ApiProblem(
        status: 403,
        type: 'entitlements/required',
        detail: 'This needs the lifetime purchase.',
        requestId: 'r1',
      ),
    );
  });

  test('accepts a null detail', () {
    expect(
      ApiProblem.fromResponse(
        404,
        '''
{"type": "about:blank", "title": "Not Found", "status": 404, "detail": null, "requestId": "r2"}''',
      ),
      const ApiProblem(status: 404, requestId: 'r2'),
    );
  });

  for (final body in ['', '<html>Bad Gateway</html>', '[]', '{"type":1}']) {
    test('keeps only the status when the body is "$body"', () {
      expect(ApiProblem.fromResponse(502, body), const ApiProblem(status: 502));
    });
  }
}
