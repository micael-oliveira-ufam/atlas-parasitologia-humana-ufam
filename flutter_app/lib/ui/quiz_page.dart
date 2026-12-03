import 'dart:math';

import 'package:flutter/material.dart';

import '../data/atlas_data.dart';
import '../data/image_quiz.dart';
import '../data/quiz_session.dart';
import 'image_viewer.dart';
import 'specimen_page.dart';
import 'theme.dart';
import 'widgets.dart';

/// Uma pergunta da sessão: de texto (com explicação e fontes) ou de imagem ("qual é o parasita?").
sealed class _Step {
  const _Step();
}

class _TextStep extends _Step {
  const _TextStep(this.item);
  final QuizItem item;
}

class _ImageStep extends _Step {
  const _ImageStep(this.item);
  final ImageQuizItem item;
}

/// Tela independente do quiz (usada a partir da página inicial).
class QuizScreen extends StatelessWidget {
  const QuizScreen({super.key, required this.data});

  final AtlasData data;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quiz')),
      body: QuizTab(data: data),
    );
  }
}

/// Aba "Quiz": escolha o modo (imagem, texto ou misto) e responda.
class QuizTab extends StatefulWidget {
  const QuizTab({super.key, required this.data});

  final AtlasData data;

  @override
  State<QuizTab> createState() => _QuizTabState();
}

class _QuizTabState extends State<QuizTab> {
  /// Sessão em andamento; null = menu de modos.
  _Run? _run;
  int _runId = 0;

  void _start(String title, List<_Step> steps) {
    setState(() => _run = _Run(id: ++_runId, title: title, steps: steps));
  }

  void _menu() => setState(() => _run = null);

  List<_Step> _textSteps(int n) => [for (final it in QuizSession(widget.data.quiz).items.take(n)) _TextStep(it)];

  List<_Step> _imageSteps(int n, String? moduleId) =>
      [for (final it in buildImageQuiz(widget.data.specimens, n: n, moduleId: moduleId)) _ImageStep(it)];

  @override
  Widget build(BuildContext context) {
    final run = _run;
    if (run != null) {
      return _Session(key: ValueKey<int>(run.id), data: widget.data, run: run, onMenu: _menu);
    }
    return _menuView(context);
  }

  Widget _menuView(BuildContext context) {
    final d = widget.data;
    final poolN = imageQuizPool(d.specimens).length;
    final groups = d.modules.where((m) => imageQuizPool(m.specimens).isNotEmpty).toList();
    final textOk = d.quiz.length >= 4;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text('Quiz de parasitologia', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('Escolha como treinar: olhe a lâmina e acerte o parasita, responda perguntas com fontes, ou misture os dois.'),
        const SizedBox(height: 16),
        _ModeCard(
          color: kTeal,
          icon: Icons.biotech,
          title: 'Qual é o parasita?',
          text: 'Veja uma fotografia de lâmina real e escolha entre 4 opções. Toque na imagem para ampliar. '
              '$poolN espécies com fotos.',
          children: [
            const Text('Escolha o grupo e comece (10 fotos):', style: TextStyle(fontSize: 12.5)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ChipBtn(label: 'Todos', onTap: () => _start('Qual é o parasita?', _imageSteps(10, null))),
                for (final m in groups)
                  _ChipBtn(label: m.title, onTap: () => _start('Qual é o parasita?', _imageSteps(10, m.id))),
              ],
            ),
          ],
        ),
        if (textOk)
          _ModeCard(
            color: kAmber,
            icon: Icons.quiz,
            title: 'Perguntas de texto',
            text: '${d.quiz.length} questões com explicação e fontes: morfologia, ciclo, diagnóstico e saúde indígena.',
            children: [
              FilledButton.icon(
                onPressed: () => _start('Perguntas de texto', _textSteps(10)),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Começar (10 questões)'),
              ),
            ],
          ),
        _ModeCard(
          color: kViolet,
          icon: Icons.shuffle,
          title: 'Desafio misto',
          text: 'Texto e imagem embaralhados: 12 questões para testar tudo de uma vez.',
          children: [
            FilledButton.icon(
              onPressed: () {
                final steps = [..._textSteps(6), ..._imageSteps(6, null)]..shuffle(Random());
                _start('Desafio misto', steps);
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text('Começar (12 questões)'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.color, required this.icon, required this.title, required this.text, required this.children});

  final Color color;
  final IconData icon;
  final String title;
  final String text;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: BoxDecoration(border: Border(left: BorderSide(color: color, width: 5)), borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: color.withAlpha(38), borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
              ],
            ),
            const SizedBox(height: 10),
            Text(text),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _ChipBtn extends StatelessWidget {
  const _ChipBtn({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(label: Text(label), onPressed: onTap);
  }
}

/// Uma sessão: a lista de perguntas e o estado (acertos, sequência, erros).
class _Run {
  const _Run({required this.id, required this.title, required this.steps});

  final int id;
  final String title;
  final List<_Step> steps;
}

class _Session extends StatefulWidget {
  const _Session({super.key, required this.data, required this.run, required this.onMenu});

  final AtlasData data;
  final _Run run;
  final VoidCallback onMenu;

  @override
  State<_Session> createState() => _SessionState();
}

class _SessionState extends State<_Session> {
  int _i = 0;
  int _score = 0;
  int _streak = 0;
  int _top = 0;
  int? _sel;
  final List<_Step> _wrong = [];

  List<_Step> get _steps => widget.run.steps;
  bool get _done => _i >= _steps.length;
  _Step get _cur => _steps[_i];

  List<String> get _options => switch (_cur) {
        _TextStep s => s.item.options,
        _ImageStep s => s.item.options,
      };

  int get _correct => switch (_cur) {
        _TextStep s => s.item.correctIndex,
        _ImageStep s => s.item.correctIndex,
      };

  void _pick(int i) {
    if (_sel != null || _done) return;
    final ok = i == _correct;
    setState(() {
      _sel = i;
      if (ok) {
        _score++;
        _streak++;
        _top = max(_top, _streak);
      } else {
        _streak = 0;
        _wrong.add(_cur);
      }
    });
  }

  void _next() => setState(() {
        _i++;
        _sel = null;
      });

  @override
  Widget build(BuildContext context) {
    if (_steps.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Não há questões disponíveis para este modo.'),
              const SizedBox(height: 12),
              FilledButton(onPressed: widget.onMenu, child: const Text('Voltar')),
            ],
          ),
        ),
      );
    }
    if (_done) return _result(context);

    final step = _cur;
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: _i / _steps.length, minHeight: 8),
        ),
        const SizedBox(height: 8),
        Text(
          '${widget.run.title} · questão ${_i + 1} de ${_steps.length} · acertos: $_score · sequência: $_streak',
          style: t.bodySmall,
        ),
        const SizedBox(height: 12),
        switch (step) {
          _TextStep s => _textBody(context, s.item),
          _ImageStep s => _imageBody(context, s.item),
        },
        const SizedBox(height: 12),
        for (var i = 0; i < _options.length; i++) _option(context, i),
        if (_sel != null) ...[
          const SizedBox(height: 8),
          switch (step) {
            _TextStep s => _textFeedback(context, s.item),
            _ImageStep s => _imageFeedback(context, s.item),
          },
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _next,
            child: Text(_i + 1 >= _steps.length ? 'Ver resultado' : 'Próxima'),
          ),
        ],
      ],
    );
  }

  Widget _textBody(BuildContext context, QuizItem it) {
    final q = it.question;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (q.category.isNotEmpty) PillWrap(pills: [Pill(q.category)]),
        if (q.title.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(q.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        ],
        if (q.context.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(q.context),
        ],
        const SizedBox(height: 12),
        Text(q.question, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _imageBody(BuildContext context, ImageQuizItem it) {
    final im = it.image;
    final sp = it.specimen;
    final group = widget.data.moduleById(sp.moduleId)?.title ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Qual é o parasita?', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Semantics(
          button: true,
          label: 'Ampliar a fotografia (zoom)',
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => ImageViewerPage(images: [im], initialIndex: 0, title: 'Qual é o parasita?'),
            )),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                children: [
                  AspectRatio(
                    aspectRatio: im.aspectRatio,
                    child: AtlasImage(im, fit: BoxFit.contain),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: Colors.black.withAlpha(150), borderRadius: BorderRadius.circular(20)),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.zoom_in, color: Colors.white, size: 18),
                          SizedBox(width: 4),
                          Text('Ampliar', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text('Qual parasita aparece nesta lâmina?', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text('Dica: grupo ${group.isEmpty ? '' : '$group '}(${sp.category}).', style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _option(BuildContext context, int i) {
    final answered = _sel != null;
    final correct = _correct;
    var tone = Tone.neutral;
    if (answered) {
      if (i == correct) {
        tone = Tone.ok;
      } else if (i == _sel) {
        tone = Tone.bad;
      }
    }
    final c = toneColors(context, tone);
    final letter = String.fromCharCode(65 + i);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: answered ? c.bg : Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: answered ? null : () => _pick(i),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: answered ? c.fg.withAlpha(40) : kTeal.withAlpha(35),
                  child: Text(letter, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: answered ? c.fg : kTeal)),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(_options[i], style: TextStyle(color: answered ? c.fg : null))),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _textFeedback(BuildContext context, QuizItem it) {
    final q = it.question;
    final ok = _sel == it.correctIndex;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Notice(q.explanation, title: ok ? 'Correto' : 'Incorreto', tone: ok ? Tone.ok : Tone.bad),
        if (q.fieldPearl != null) Notice(q.fieldPearl!, title: 'Pérola de bancada', tone: Tone.neutral),
        if (q.refs.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Fontes: ${q.refs.map(refShort).join('; ')}', style: Theme.of(context).textTheme.bodySmall),
          ),
      ],
    );
  }

  Widget _imageFeedback(BuildContext context, ImageQuizItem it) {
    final im = it.image;
    final sp = it.specimen;
    final ok = _sel == it.correctIndex;
    final disease = briefText(sp.disease);
    final notice = im.confidence != null && im.confidence != 'confirmada' && im.confidence != 'alta' ? im.confidenceLabel : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Notice(
          '${ok ? 'Correto! ' : 'Não foi dessa vez. '}Resposta: ${speciesLabel(sp)}.${disease.isEmpty ? '' : ' Doença: $disease'}',
          title: ok ? 'Correto' : 'Incorreto',
          tone: ok ? Tone.ok : Tone.bad,
        ),
        if (im.caption != null && im.caption!.isNotEmpty)
          Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(im.caption!, style: Theme.of(context).textTheme.bodySmall)),
        if (notice != null)
          Notice(
            'Atenção: ${notice[0].toLowerCase()}${notice.substring(1)}. Em lâmina real, confirme por morfologia, medidas e, se preciso, com o docente.',
            title: 'Identificação',
            tone: Tone.warn,
          ),
        Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(im.creditLine, style: Theme.of(context).textTheme.bodySmall)),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SpecimenPage(specimen: sp))),
          icon: const Icon(Icons.menu_book_outlined),
          label: Text('Abrir a ficha de ${speciesLabel(sp)}'),
        ),
      ],
    );
  }

  Widget _result(BuildContext context) {
    final total = _steps.length;
    final pct = (_score * 100 / total).round();
    final msg = pct == 100
        ? 'Perfeito!'
        : pct >= 70
            ? 'Muito bem!'
            : pct >= 40
                ? 'Bom começo: revise e tente de novo.'
                : 'Vale revisar as fichas e tentar outra vez.';
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(widget.run.title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        Center(
          child: Icon(pct >= 70 ? Icons.emoji_events_rounded : Icons.flag_rounded, size: 72, color: pct >= 70 ? kAmber : kTeal),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text('$pct%', style: Theme.of(context).textTheme.displayMedium?.copyWith(fontWeight: FontWeight.w800)),
        ),
        Center(child: Text('$msg $_score de $total corretas.', textAlign: TextAlign.center)),
        Center(child: Text('Maior sequência de acertos: $_top.', style: Theme.of(context).textTheme.bodySmall)),
        const SizedBox(height: 20),
        if (_wrong.isEmpty)
          const Center(child: Text('Você acertou todas.'))
        else ...[
          Text('Para revisar', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final s in _wrong) _reviewTile(context, s),
        ],
        const SizedBox(height: 20),
        FilledButton(onPressed: widget.onMenu, child: const Text('Jogar de novo')),
      ],
    );
  }

  Widget _reviewTile(BuildContext context, _Step s) {
    return switch (s) {
      _ImageStep st => Card(
          child: ListTile(
            leading: const Icon(Icons.biotech_outlined),
            title: Text('Era ${speciesLabel(st.item.specimen)}'),
            subtitle: const Text('Veja a ficha para comparar com a lâmina.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SpecimenPage(specimen: st.item.specimen))),
          ),
        ),
      _TextStep st => Card(
          child: ListTile(
            title: Text(st.item.question.title.isEmpty ? st.item.question.question : st.item.question.title),
            subtitle: Text(st.item.question.explanation),
          ),
        ),
    };
  }
}
