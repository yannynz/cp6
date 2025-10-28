import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:http/http.dart' as http;

import '../../core/env.dart';
import '../../core/errors.dart';
import '../../core/result.dart';
import '../models/models.dart';

class AiService {
  AiService({
    FirebaseAI? firebaseAI,
    http.Client? httpClient,
  })  : _firebaseAi = firebaseAI ?? FirebaseAI.googleAI(),
        _httpClient = httpClient ?? http.Client();

  final FirebaseAI _firebaseAi;
  final http.Client _httpClient;

  static const _modelName = 'gemini-2.5-flash';

  static final Schema _receiptSchema = Schema.object(
    properties: {
      'store': Schema.string(),
      'total': Schema.number(),
      'category': Schema.enumString(
        enumValues: ReceiptCategory.values.map((e) => e.name).toList(),
      ),
      'ts': Schema.string(),
      'rawDate': Schema.string(nullable: true),
    },
    optionalProperties: ['rawDate'],
  );

  Future<Result<ReceiptExtraction>> extractReceipt(Uint8List bytes) async {
    try {
      if (Env.useMockAi) {
        return _extractWithMock(bytes);
      }

      final model = _firebaseAi.generativeModel(model: _modelName);
      final content = [
        Content.system(
          'Você analisa notas fiscais brasileiras e retorna JSON seguindo o schema.',
        ),
        Content.text(
          'Extraia total, estabelecimento, categoria e data/hora do cupom. '
          'O total deve estar em BRL, e a data deve vir no formato ISO 8601 '
          'com timezone America/Sao_Paulo.',
        ),
        Content.inlineData('image/jpeg', bytes),
      ];
      final response = await model.generateContent(
        content,
        generationConfig: GenerationConfig(
          temperature: 0.2,
          responseMimeType: 'application/json',
          responseSchema: _receiptSchema,
        ),
      );

      final payload = response.text;
      if (payload == null || payload.isEmpty) {
        return Failure(
          AppException(
            code: 'ai/empty-response',
            message: 'A IA não retornou dados para o recibo.',
          ),
        );
      }

      final mapped = jsonDecode(payload) as Map<String, dynamic>;
      return Success(ReceiptExtraction.fromMap(mapped));
    } on FirebaseAIException catch (e, stack) {
      return Failure(
        AppException(
          code: 'ai/error',
          message: e.message,
          cause: e,
          stackTrace: stack,
        ),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'ai/unknown',
          message: 'Erro inesperado na extração do recibo.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }

  Future<Result<InsightSummary>> generateInsights(
    Map<String, dynamic> aggregatedData,
  ) async {
    try {
      if (Env.useMockAi) {
        return _insightsWithMock(aggregatedData);
      }

      final model = _firebaseAi.generativeModel(model: _modelName);
      final content = [
        Content.system(
          'Você é um analista financeiro pessoal. Traga até 3 insights '
          'curtos e uma recomendação objetiva com base nos gastos.',
        ),
        Content.text(
          '''Dados em JSON:
${jsonEncode(aggregatedData)}
Responda em JSON com os campos:
- points: lista de até 3 bullet points.
- recommendation: texto curto.
Use português claro.''',
        ),
      ];

      final response = await model.generateContent(
        content,
        generationConfig: GenerationConfig(
          temperature: 0.4,
          responseMimeType: 'application/json',
        ),
      );
      final payload = response.text;
      if (payload == null || payload.isEmpty) {
        return const Success(InsightSummary(points: [], recommendation: 'Sem insights.'));
      }
      final mapped = jsonDecode(payload) as Map<String, dynamic>;
      return Success(InsightSummary.fromMap(mapped));
    } on FirebaseAIException catch (e, stack) {
      return Failure(
        AppException(
          code: 'ai/error',
          message: e.message,
          cause: e,
          stackTrace: stack,
        ),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'ai/unknown',
          message: 'Erro inesperado ao gerar insights.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }

  Future<Result<String>> chat({
    required String question,
    required Map<String, dynamic> spendingSummary,
  }) async {
    try {
      if (Env.useMockAi) {
        return _chatWithMock(question: question, summary: spendingSummary);
      }

      final model = _firebaseAi.generativeModel(model: _modelName);
      final content = [
        Content.system(
          'Você ajuda usuários a entender gastos pessoais. Seja breve e claro.',
        ),
        Content.text(
          '''Resumo de gastos em JSON:
${jsonEncode(spendingSummary)}''',
        ),
        Content.text('Pergunta: $question'),
      ];
      final response = await model.generateContent(content);
      final payload = response.text?.trim();
      if (payload == null || payload.isEmpty) {
        return const Success('Não encontrei uma resposta no momento.');
      }
      return Success(payload);
    } on FirebaseAIException catch (e, stack) {
      return Failure(
        AppException(
          code: 'ai/error',
          message: e.message,
          cause: e,
          stackTrace: stack,
        ),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'ai/unknown',
          message: 'Erro inesperado no chat.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }

  Future<Result<ReceiptExtraction>> _extractWithMock(Uint8List bytes) async {
    try {
      final uri = Uri.parse('${Env.mockAiUrl}/extract');
      final response = await _httpClient.post(
        uri,
        headers: {
          'Content-Type': 'application/octet-stream',
        },
        body: bytes,
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final jsonBody = jsonDecode(response.body) as Map<String, dynamic>;
        return Success(ReceiptExtraction.fromMap(jsonBody));
      }
      return Failure(
        AppException(
          code: 'mock/bad-status',
          message: 'Mock IA retornou status ${response.statusCode}.',
        ),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'mock/extract-failed',
          message: 'Falha ao usar mock de IA.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }

  Future<Result<InsightSummary>> _insightsWithMock(
      Map<String, dynamic> payload) async {
    try {
      final uri = Uri.parse('${Env.mockAiUrl}/insights');
      final response = await _httpClient.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final jsonBody = jsonDecode(response.body) as Map<String, dynamic>;
        return Success(InsightSummary.fromMap(jsonBody));
      }
      return Failure(
        AppException(
          code: 'mock/bad-status',
          message: 'Mock IA retornou status ${response.statusCode}.',
        ),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'mock/insights-failed',
          message: 'Falha ao gerar insights no mock.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }

  Future<Result<String>> _chatWithMock({
    required String question,
    required Map<String, dynamic> summary,
  }) async {
    try {
      final uri = Uri.parse('${Env.mockAiUrl}/chat');
      final response = await _httpClient.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'question': question,
          'summary': summary,
        }),
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final jsonBody = jsonDecode(response.body) as Map<String, dynamic>;
        return Success(jsonBody['text'] as String? ?? '');
      }
      return Failure(
        AppException(
          code: 'mock/bad-status',
          message: 'Mock IA retornou status ${response.statusCode}.',
        ),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'mock/chat-failed',
          message: 'Falha ao usar mock de IA.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }
}
