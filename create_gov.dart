import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  final url = Uri.parse('https://aqsxerfhmeurrjrjruoi.supabase.co/rest/v1/users?email=eq.santosaraditya456@gmail.com');
  final response = await http.patch(
    url,
    headers: {
      'apikey': 'sb_publishable_LUefZnaDPRl_4sxSYF1pVw_gUIK0J8A',
      'Content-Type': 'application/json',
      'Prefer': 'return=representation',
    },
    body: jsonEncode({
      'role': 'pemerintah',
    }),
  );
  print(response.statusCode);
  print(response.body);
}
