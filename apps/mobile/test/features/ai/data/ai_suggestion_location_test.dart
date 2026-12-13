import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/ai/application/ai_current_location_service.dart';
import 'package:vinscent/features/ai/data/ai_proactive_suggestion_repository.dart';

void main() {
  test('첫 서버 요청에서 좌표를 소수 둘째 자리로 제한한다', () {
    expect(
      suggestionLocationBody(
        const AiCurrentLocation(latitude: 37.56654, longitude: -122.41941),
      ),
      {'latitude': 37.57, 'longitude': -122.42},
    );
  });
  test('위치 거부나 범위 밖의 값은 좌표 없이 전송한다', () {
    expect(suggestionLocationBody(null), isEmpty);
    expect(
      suggestionLocationBody(
        const AiCurrentLocation(latitude: double.nan, longitude: 123),
      ),
      isEmpty,
    );
    expect(
      suggestionLocationBody(
        const AiCurrentLocation(latitude: 0, longitude: 181),
      ),
      isEmpty,
    );
  });
}
