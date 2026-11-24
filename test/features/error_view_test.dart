import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/app/error_view.dart';

void main() {
  testWidgets('hata görünümü anlaşılır mesaj gösterir', (tester) async {
    await tester.pumpWidget(const AppErrorView());
    expect(find.textContaining('Bu bölüm gösterilemedi'), findsOneWidget);
  });
}
