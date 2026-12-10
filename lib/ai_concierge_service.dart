import 'package:firebase_ai/firebase_ai.dart';

abstract class HotelAiConcierge {
  Future<String> getRecommendation({
    required String roomType,
    required int guests,
    required bool includeBreakfast,
    required String specialRequest,
  });
}

class FirebaseHotelAiConcierge implements HotelAiConcierge {
  @override
  Future<String> getRecommendation({
    required String roomType,
    required int guests,
    required bool includeBreakfast,
    required String specialRequest,
  }) async {
    final model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.5-flash-lite',
    );

    final prompt = '''
You are the friendly AI Concierge at The Pretty Resort in Bintulu, Sarawak.
A guest is booking a stay with these details:
- Room type: $roomType
- Number of guests: $guests
- Breakfast included: ${includeBreakfast ? 'Yes' : 'No'}
- Special request: ${specialRequest.isEmpty ? 'None' : specialRequest}

In 3 short bullet points, suggest:
1. A tailored room/stay tip for their group size.
2. One local Bintulu dining or seaside activity nearby.
3. A quick reminder based on their breakfast or special request choice.
Keep the tone warm, concise, and helpful.
''';

    final response = await model.generateContent([Content.text(prompt)]);
    return response.text ?? 'Unable to generate a recommendation right now.';
  }
}