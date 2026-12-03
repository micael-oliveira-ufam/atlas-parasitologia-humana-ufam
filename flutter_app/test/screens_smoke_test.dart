import 'dart:io';

import 'package:atlas_parasitologia/data/atlas_data.dart';
import 'package:atlas_parasitologia/ui/downloads_page.dart';
import 'package:atlas_parasitologia/ui/home_page.dart';
import 'package:atlas_parasitologia/ui/quiz_page.dart';
import 'package:atlas_parasitologia/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<String> diskReader(String key) => File(key).readAsString();

/// Tamanho de celular (lógico), para pegar overflow no layout que o usuário vai ver.
const _phone = Size(390, 844);

Widget _app(Widget home) => MaterialApp(theme: buildTheme(Brightness.light), home: home);

void main() {
  late AtlasData data;

  setUpAll(() async {
    data = await AtlasData.load(read: diskReader);
  });

  testWidgets('Atlas: cartão do parasita do dia e atalhos aparecem sem erro', (tester) async {
    tester.view.physicalSize = _phone * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(_app(HomePage(data: data)));
    await tester.pump();
    expect(find.text('PARASITA DO DIA'), findsOneWidget);
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Downloads'), 200, scrollable: list);
    expect(find.text('Downloads'), findsOneWidget);
    expect(find.text('Quiz'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Quiz: menu, sessão de imagem, resposta e feedback', (tester) async {
    tester.view.physicalSize = _phone * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(_app(Scaffold(body: QuizTab(data: data))));
    await tester.pump();
    expect(find.text('Qual é o parasita?'), findsOneWidget);
    final qlist = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Desafio misto'), 200, scrollable: qlist);
    expect(find.text('Perguntas de texto'), findsOneWidget);
    expect(find.text('Desafio misto'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Qual é o parasita?'), -200, scrollable: qlist);

    // começa o quiz de imagem com todos os grupos
    await tester.tap(find.widgetWithText(ActionChip, 'Todos').first);
    await tester.pump();
    expect(find.textContaining('questão 1 de 10'), findsOneWidget);
    expect(find.text('Qual parasita aparece nesta lâmina?'), findsOneWidget);

    // responde a primeira alternativa e confere o feedback e o botão "Próxima"
    // toca na alternativa A (não na foto, que abre o zoom)
    await tester.tap(find.ancestor(of: find.text('A'), matching: find.byType(InkWell)).first);
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Próxima'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Resposta: '), findsOneWidget);
    expect(find.text('Próxima'), findsOneWidget);
    expect(find.text('Abrir a ficha de ' ) , findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Downloads: três materiais com botão de copiar endereço', (tester) async {
    tester.view.physicalSize = _phone * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(_app(const DownloadsPage()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Atlas em PDF'), findsOneWidget);
    expect(find.text('Atlas em Word'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Atlas oficial da OPAS'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Atlas oficial da OPAS'), findsOneWidget);
    expect(find.text('Copiar endereço'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
