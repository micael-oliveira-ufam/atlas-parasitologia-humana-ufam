import 'dart:io';
import 'dart:math';

import 'package:atlas_parasitologia/data/atlas_data.dart';
import 'package:atlas_parasitologia/data/image_quiz.dart';
import 'package:flutter_test/flutter_test.dart';

Future<String> diskReader(String key) => File(key).readAsString();

void main() {
  late AtlasData data;

  setUpAll(() async {
    data = await AtlasData.load(read: diskReader);
  });

  test('pool: só espécies publicadas com microfotografia (como no site)', () {
    final pool = imageQuizPool(data.specimens);
    expect(pool.length, 12);
    expect(pool.every((s) => s.status == 'publicado'), isTrue);
    expect(pool.every((s) => s.images.any((i) => i.isMicrograph)), isTrue);
    // "em revisão" fica de fora
    expect(pool.any((s) => s.status == 'revisar'), isFalse);
  });

  test('perguntas: 4 alternativas, gabarito consistente e foto de microscopia', () {
    final qs = buildImageQuiz(data.specimens, n: 10, random: Random(7));
    expect(qs.length, 10);
    for (final q in qs) {
      expect(q.options.length, 4);
      expect(q.options.toSet().length, 4, reason: 'alternativas repetidas');
      expect(q.options[q.correctIndex], speciesLabel(q.specimen));
      expect(q.image.isMicrograph, isTrue);
      expect(q.image.assetPath, startsWith('assets/img/'));
    }
  });

  test('filtro por módulo: as respostas corretas são do módulo escolhido', () {
    final qs = buildImageQuiz(data.specimens, n: 12, moduleId: 'protozoarios', random: Random(3));
    expect(qs, isNotEmpty);
    expect(qs.every((q) => q.specimen.moduleId == 'protozoarios'), isTrue);
  });

  test('mesma semente, mesma sequência (reprodutível)', () {
    String fingerprint(int seed) => buildImageQuiz(data.specimens, n: 10, random: Random(seed))
        .map((q) => '${q.specimen.id}:${q.correctIndex}:${q.image.file}')
        .join('|');
    expect(fingerprint(42), fingerprint(42));
  });

  test('briefText: primeira frase, como no site', () {
    expect(briefText('Frase um. Frase dois.'), 'Frase um.');
    expect(briefText(null), '');
    expect(briefText('Sem ponto final'), 'Sem ponto final');
  });
}
