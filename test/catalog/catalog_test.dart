import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';

int count(ExamType exam) => getExam(exam).tests
    .expand((test) => test.subjects)
    .fold(0, (sum, s) => sum + s.questionCount);

Iterable<SubjectDef> allSubjects() => appCatalog.exams.values
    .expand((exam) => exam.tests)
    .expand((test) => test.subjects);

void main() {
  test('katalog sürümü ve toplam soru sayıları doğrudur', () {
    expect(appCatalog.version, '2026.1');
    expect(count(ExamType.tyt), 120);
    expect(count(ExamType.ayt), 160);
    expect(getExam(ExamType.tyt).durationMinutes, 165);
    expect(getExam(ExamType.ayt).durationMinutes, 180);
  });

  test('alt ders soru sayıları tasarım belgesiyle aynıdır', () {
    const expected = {
      'tyt.turkce': 40,
      'tyt.tarih': 5,
      'tyt.cografya': 5,
      'tyt.felsefe': 5,
      'tyt.din': 5,
      'tyt.matematik': 40,
      'tyt.fizik': 7,
      'tyt.kimya': 7,
      'tyt.biyoloji': 6,
      'ayt.matematik': 40,
      'ayt.edebiyat': 24,
      'ayt.tarih1': 10,
      'ayt.cografya1': 6,
      'ayt.tarih2': 11,
      'ayt.cografya2': 11,
      'ayt.felsefe': 12,
      'ayt.din': 6,
      'ayt.fizik': 14,
      'ayt.kimya': 13,
      'ayt.biyoloji': 13,
    };
    expect({for (final s in allSubjects()) s.id: s.questionCount}, expected);
  });

  test('testler beklenen soru toplamını verir', () {
    for (final exam in appCatalog.exams.values) {
      for (final t in exam.tests) {
        final total = t.subjects.fold(0, (sum, s) => sum + s.questionCount);
        final isShort = t.id == 'tyt-sosyal' || t.id == 'tyt-fen';
        expect(total, isShort ? 20 : 40, reason: t.id);
      }
    }
  });

  test('Din satırları giriş etiketini taşır', () {
    expect(getSubject('tyt.din')?.entryLabel, 'Din / Ek Felsefe');
    expect(getSubject('ayt.din')?.entryLabel, 'Din / Ek Felsefe');
    expect(getSubject('tyt.din')?.name, 'Din Kültürü');
  });

  test('alanlar doğru AYT testlerini getirir', () {
    expect(getTestsForAttempt(ExamType.ayt, Track.say).map((t) => t.id), [
      'ayt-matematik',
      'ayt-fen',
    ]);
    expect(getTestsForAttempt(ExamType.ayt, Track.ea).map((t) => t.id), [
      'ayt-matematik',
      'ayt-edebiyat-sos1',
    ]);
    expect(getTestsForAttempt(ExamType.ayt, Track.soz).map((t) => t.id), [
      'ayt-edebiyat-sos1',
      'ayt-sos2',
    ]);
    expect(getTestsForAttempt(ExamType.tyt, null), hasLength(4));
  });

  test('AYT alan olmadan istenirse hata verir', () {
    expect(() => getTestsForAttempt(ExamType.ayt, null), throwsArgumentError);
  });

  test('en yüksek net sınava ve alana göre hesaplanır', () {
    expect(getMaxNet(ExamType.tyt, null), 120);
    for (final track in Track.values) {
      expect(getMaxNet(ExamType.ayt, track), 80);
    }
  });

  test('konu kimlikleri benzersizdir ve kalıba uyar', () {
    final pattern = RegExp(r'^(tyt|ayt)\.[a-z0-9]+\.[a-z0-9-]+$');
    final ids = <String>{};
    for (final subject in allSubjects()) {
      for (final group in subject.topicGroups) {
        for (final topic in group.topics) {
          expect(pattern.hasMatch(topic.id), isTrue, reason: topic.id);
          expect(
            topic.id.startsWith('${subject.id}.'),
            isTrue,
            reason: topic.id,
          );
          expect(ids.add(topic.id), isTrue, reason: 'tekrar: ${topic.id}');
        }
      }
    }
  });

  test('her alt dersin en az bir konusu vardır', () {
    for (final subject in allSubjects()) {
      final topics = subject.topicGroups.expand((group) => group.topics);
      expect(topics, isNotEmpty, reason: subject.id);
    }
  });

  test('konu grupları korunur', () {
    final math = getSubject('ayt.felsefe')!;
    expect(math.topicGroups.map((g) => g.name), [
      'Felsefe',
      'Psikoloji',
      'Sosyoloji',
      'Mantık',
    ]);
    expect(
      getTopicName('tyt.matematik.kar-zarar-problemleri'),
      'Kâr-Zarar Problemleri',
    );
  });

  test('adlar bulunur, bilinmeyen kimlik güvenli metin döndürür', () {
    expect(getSubjectName('ayt.tarih1'), 'Tarih-1');
    expect(getSubjectName('tyt.yok'), 'Bilinmeyen ders');
    expect(getTopicName('tyt.yok.konu'), 'Bilinmeyen konu');
  });

  test('katalogdan çıkan ders ve konu adı korunur', () {
    const retired = Catalog(
      version: 'test',
      exams: {},
      trackTests: {},
      retiredNames: {'tyt.eski': 'Eski Ders', 'tyt.eski.konu': 'Eski Konu'},
    );
    expect(getSubjectName('tyt.eski', catalog: retired), 'Eski Ders');
    expect(getTopicName('tyt.eski.konu', catalog: retired), 'Eski Konu');
  });
}
