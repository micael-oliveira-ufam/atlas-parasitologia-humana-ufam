import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';
import 'widgets.dart';

/// Endereço base dos arquivos publicados no site (o app não baixa nada: é offline e não pede permissão de rede).
const String kDownloadsBase = 'https://micael-oliveira-ufam.github.io/atlas-parasitologia-humana-ufam/assets/downloads/';

class _Item {
  const _Item({required this.file, required this.title, required this.description, required this.icon, required this.color});

  final String file;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
}

const _items = <_Item>[
  _Item(
    file: 'Atlas_Parasitologia_Humana_UFAM.pdf',
    title: 'Atlas em PDF',
    description: 'Atlas completo do site: capa, capítulos, fichas das espécies, guia de artefatos e referências. Para ler e imprimir.',
    icon: Icons.picture_as_pdf_outlined,
    color: kTeal,
  ),
  _Item(
    file: 'Atlas_Parasitologia_Humana_UFAM.docx',
    title: 'Atlas em Word',
    description: 'O mesmo conteúdo em DOCX, para copiar trechos e adaptar em aulas e trabalhos.',
    icon: Icons.description_outlined,
    color: kViolet,
  ),
  _Item(
    file: 'OPAS_Pranchas_diagnostico_parasitos_intestinais_2ed_2020.pdf',
    title: 'Atlas oficial da OPAS',
    description: 'Cópia integral e sem alterações das Pranchas para o diagnóstico de parasitos intestinais (OPAS/OMS, 2ª ed., 2020). '
        'Licença CC BY-NC-SA 3.0 IGO. Sem endosso da OPAS.',
    icon: Icons.menu_book_outlined,
    color: kAmber,
  ),
];

/// Lê o manifesto gerado pelo sincronizador (tamanho e SHA-256). Se faltar, a página continua funcionando.
Future<Map<String, dynamic>?> _loadManifest() async {
  try {
    final raw = await rootBundle.loadString('assets/data/downloads.json');
    return json.decode(raw) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
}

String _mb(int bytes) => '${(bytes / 1048576).toStringAsFixed(1).replaceAll('.', ',')} MB';

/// Página com os materiais para baixar pelo navegador do aparelho.
class DownloadsPage extends StatefulWidget {
  const DownloadsPage({super.key});

  @override
  State<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends State<DownloadsPage> {
  late final Future<Map<String, dynamic>?> _manifest = _loadManifest();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Downloads')),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _manifest,
        builder: (context, snap) {
          final files = (snap.data?['arquivos'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
          final gerado = snap.data?['geradoEm'] as String?;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              const Notice(
                'Os arquivos não ficam dentro do app, para mantê-lo leve e sem permissão de rede. '
                'Toque em "Copiar endereço" e abra o link no navegador do aparelho.',
                title: 'Como baixar',
                tone: Tone.neutral,
              ),
              const SizedBox(height: 12),
              for (final it in _items) _DownloadCard(item: it, meta: files[it.file] as Map<String, dynamic>?),
              if (snap.connectionState == ConnectionState.done && snap.data == null)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Não foi possível ler o manifesto dos arquivos. Os endereços continuam válidos.'),
                ),
              if (gerado != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text('Manifesto gerado em ${gerado.split('-').reversed.join('/')}.',
                      style: Theme.of(context).textTheme.bodySmall),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _DownloadCard extends StatelessWidget {
  const _DownloadCard({required this.item, required this.meta});

  final _Item item;
  final Map<String, dynamic>? meta;

  @override
  Widget build(BuildContext context) {
    final url = '$kDownloadsBase${item.file}';
    final bytes = meta?['bytes'] as int?;
    final sha = meta?['sha256'] as String?;
    final t = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: item.color.withAlpha(40), borderRadius: BorderRadius.circular(12)),
                  child: Icon(item.icon, color: item.color),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(item.title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
              ],
            ),
            const SizedBox(height: 10),
            Text(item.description),
            const SizedBox(height: 8),
            Text(
              [if (bytes != null) _mb(bytes), item.file.endsWith('.pdf') ? 'PDF' : 'DOCX'].join(' · '),
              style: t.bodySmall,
            ),
            if (sha != null) ...[
              const SizedBox(height: 6),
              SelectableText('SHA-256: $sha', style: t.bodySmall?.copyWith(fontFamily: 'monospace', fontSize: 11)),
            ],
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () => copyText(context, url, 'Endereço copiado. Abra no navegador do aparelho.'),
              icon: const Icon(Icons.link),
              label: const Text('Copiar endereço'),
            ),
          ],
        ),
      ),
    );
  }
}
