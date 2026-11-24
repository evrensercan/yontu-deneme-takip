import 'catalog_types.dart';
import 'topics_ayt.dart';
import 'topics_tyt.dart';

const String _dinEntryLabel = 'Din / Ek Felsefe';

/// Soru dağılımı 2026 YKS yapısına göredir. 2027 kılavuzu çıkınca kontrol edilir.
const Catalog appCatalog = Catalog(
  version: '2026.1',
  exams: {
    ExamType.tyt: ExamDef(
      id: ExamType.tyt,
      durationMinutes: 165,
      tests: [
        TestDef(
          id: 'tyt-turkce',
          name: 'Türkçe',
          subjects: [
            SubjectDef(
              id: 'tyt.turkce',
              name: 'Türkçe',
              questionCount: 40,
              topicGroups: tytTurkceTopics,
            ),
          ],
        ),
        TestDef(
          id: 'tyt-sosyal',
          name: 'Sosyal Bilimler',
          subjects: [
            SubjectDef(
              id: 'tyt.tarih',
              name: 'Tarih',
              questionCount: 5,
              topicGroups: tytTarihTopics,
            ),
            SubjectDef(
              id: 'tyt.cografya',
              name: 'Coğrafya',
              questionCount: 5,
              topicGroups: tytCografyaTopics,
            ),
            SubjectDef(
              id: 'tyt.felsefe',
              name: 'Felsefe',
              questionCount: 5,
              topicGroups: tytFelsefeTopics,
            ),
            SubjectDef(
              id: 'tyt.din',
              name: 'Din Kültürü',
              entryLabel: _dinEntryLabel,
              questionCount: 5,
              topicGroups: tytDinTopics,
            ),
          ],
        ),
        TestDef(
          id: 'tyt-matematik',
          name: 'Temel Matematik',
          subjects: [
            SubjectDef(
              id: 'tyt.matematik',
              name: 'Matematik',
              questionCount: 40,
              topicGroups: tytMatematikTopics,
            ),
          ],
        ),
        TestDef(
          id: 'tyt-fen',
          name: 'Fen Bilimleri',
          subjects: [
            SubjectDef(
              id: 'tyt.fizik',
              name: 'Fizik',
              questionCount: 7,
              topicGroups: tytFizikTopics,
            ),
            SubjectDef(
              id: 'tyt.kimya',
              name: 'Kimya',
              questionCount: 7,
              topicGroups: tytKimyaTopics,
            ),
            SubjectDef(
              id: 'tyt.biyoloji',
              name: 'Biyoloji',
              questionCount: 6,
              topicGroups: tytBiyolojiTopics,
            ),
          ],
        ),
      ],
    ),
    ExamType.ayt: ExamDef(
      id: ExamType.ayt,
      durationMinutes: 180,
      tests: [
        TestDef(
          id: 'ayt-matematik',
          name: 'Matematik',
          subjects: [
            SubjectDef(
              id: 'ayt.matematik',
              name: 'Matematik',
              questionCount: 40,
              topicGroups: aytMatematikTopics,
            ),
          ],
        ),
        TestDef(
          id: 'ayt-edebiyat-sos1',
          name: 'Edebiyat-Sosyal 1',
          subjects: [
            SubjectDef(
              id: 'ayt.edebiyat',
              name: 'Türk Dili ve Edebiyatı',
              questionCount: 24,
              topicGroups: aytEdebiyatTopics,
            ),
            SubjectDef(
              id: 'ayt.tarih1',
              name: 'Tarih-1',
              questionCount: 10,
              topicGroups: aytTarih1Topics,
            ),
            SubjectDef(
              id: 'ayt.cografya1',
              name: 'Coğrafya-1',
              questionCount: 6,
              topicGroups: aytCografya1Topics,
            ),
          ],
        ),
        TestDef(
          id: 'ayt-sos2',
          name: 'Sosyal Bilimler 2',
          subjects: [
            SubjectDef(
              id: 'ayt.tarih2',
              name: 'Tarih-2',
              questionCount: 11,
              topicGroups: aytTarih2Topics,
            ),
            SubjectDef(
              id: 'ayt.cografya2',
              name: 'Coğrafya-2',
              questionCount: 11,
              topicGroups: aytCografya2Topics,
            ),
            SubjectDef(
              id: 'ayt.felsefe',
              name: 'Felsefe Grubu',
              questionCount: 12,
              topicGroups: aytFelsefeTopics,
            ),
            SubjectDef(
              id: 'ayt.din',
              name: 'Din Kültürü',
              entryLabel: _dinEntryLabel,
              questionCount: 6,
              topicGroups: aytDinTopics,
            ),
          ],
        ),
        TestDef(
          id: 'ayt-fen',
          name: 'Fen Bilimleri',
          subjects: [
            SubjectDef(
              id: 'ayt.fizik',
              name: 'Fizik',
              questionCount: 14,
              topicGroups: aytFizikTopics,
            ),
            SubjectDef(
              id: 'ayt.kimya',
              name: 'Kimya',
              questionCount: 13,
              topicGroups: aytKimyaTopics,
            ),
            SubjectDef(
              id: 'ayt.biyoloji',
              name: 'Biyoloji',
              questionCount: 13,
              topicGroups: aytBiyolojiTopics,
            ),
          ],
        ),
      ],
    ),
  },
  trackTests: {
    Track.say: ['ayt-matematik', 'ayt-fen'],
    Track.ea: ['ayt-matematik', 'ayt-edebiyat-sos1'],
    Track.soz: ['ayt-edebiyat-sos1', 'ayt-sos2'],
  },
  retiredNames: {},
);
