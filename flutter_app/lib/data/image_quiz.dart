import 'dart:math';

import 'models.dart';

/// Uma pergunta do quiz de imagem: "qual é o parasita?" diante de uma microfotografia real.
/// As alternativas são nomes comuns já embaralhados; [correctIndex] aponta para a espécie da lâmina.
class ImageQuizItem {
  const ImageQuizItem({
    required this.specimen,
    required this.image,
    required this.options,
    required this.correctIndex,
  });

  final Specimen specimen;
  final ImageItem image;
  final List<String> options;
  final int correctIndex;
}

/// Nome curto exibido nas alternativas (sem o nome científico entre parênteses).
String speciesLabel(Specimen s) => s.commonName.split(' (').first;

/// Primeira frase de um texto (mesma regra do site, função `brief`).
String briefText(String? text) {
  if (text == null || text.trim().isEmpty) return '';
  final m = RegExp(r'^.*?\.(?=\s|$)', dotAll: true).firstMatch(text.trim());
  return m == null ? text.trim() : m.group(0)!;
}

/// Espécies publicadas com ao menos uma microfotografia. Espécies "em revisão" ficam de fora,
/// como no site: a identificação delas ainda não está confirmada.
List<Specimen> imageQuizPool(Iterable<Specimen> all) =>
    all.where((s) => s.status == 'publicado' && s.images.any((i) => i.isMicrograph)).toList();

/// Monta [n] perguntas de imagem. Com [moduleId], usa só as espécies daquele módulo; as alternativas
/// erradas preferem espécies do mesmo módulo, para que a pergunta seja difícil de verdade.
/// Com [random] fixo, o resultado é reproduzível (usado nos testes).
List<ImageQuizItem> buildImageQuiz(List<Specimen> all, {int n = 10, String? moduleId, Random? random}) {
  final rnd = random ?? Random();
  final pool = imageQuizPool(all);
  if (pool.length < 4) return const [];
  final base = moduleId == null ? pool : pool.where((s) => s.moduleId == moduleId).toList();
  if (base.isEmpty) return const [];

  final out = <ImageQuizItem>[];
  var bag = <Specimen>[];
  while (out.length < n) {
    if (bag.isEmpty) bag = [...base]..shuffle(rnd);
    final sp = bag.removeLast();
    final micro = sp.images.where((i) => i.isMicrograph).toList()..shuffle(rnd);
    final same = (pool.where((x) => x.id != sp.id && x.moduleId == sp.moduleId).toList()..shuffle(rnd)).take(2).toList();
    final others = (pool.where((x) => x.id != sp.id && !same.contains(x)).toList()..shuffle(rnd)).take(3 - same.length);
    final opts = [sp, ...same, ...others]..shuffle(rnd);
    out.add(ImageQuizItem(
      specimen: sp,
      image: micro.first,
      options: [for (final o in opts) speciesLabel(o)],
      correctIndex: opts.indexOf(sp),
    ));
  }
  return out;
}
